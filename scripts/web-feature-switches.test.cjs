// Settings → Timeline & sending → Timeline features against the packaged server (FERRY_BIN): switches
// that hide Favorites, Tags, inline players, the play bar, the expiry timer and Auto-cleanup in this
// browser only. Each takes effect at once, survives a reload and never writes to the server.
// node --test scripts/web-feature-switches.test.cjs
const {test} = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const {startFixture, sendText} = require('./web-test-fixture.cjs');
const {openMessageActions, openChatView} = require('../internal/webui/test-actions.cjs');

const options = {contextOptions: {reducedMotion: 'reduce', locale: 'en-US', colorScheme: 'light'}};
const article = (p, text, root = '#messages') => p.locator(`${root} article.message`).filter({hasText: text});
const txt = (name, body = name) => ({name, mimeType: 'text/plain', buffer: Buffer.from(body)});
const SWITCHES = [['show-favorites', 'Favorites'], ['show-tags', 'Tags'], ['show-media-players', 'Inline audio and video'],
  ['play-bar', 'Play bar'], ['show-expiry', 'Expiring messages'], ['show-auto-cleanup', 'Auto-cleanup']];

async function api(p, pathname, method = 'GET', body) {
  return p.evaluate(async ({pathname, method, body}) => {
    const r = await fetch(pathname, {method, redirect: 'error', headers: {Authorization: `Bearer ${localStorage.getItem('ferry_device_token')}`,
      'Content-Type': 'application/json'}, body: body === undefined ? undefined : JSON.stringify(body)});
    return {status: r.status, json: await r.json()};
  }, {pathname, method, body});
}
async function ok(p, pathname, method, body, status = 200) {
  const reply = await api(p, pathname, method, body);
  assert.equal(reply.status, status, `${method || 'GET'} ${pathname}: ${JSON.stringify(reply.json)}`);
  return reply.json;
}
// Every Ferry API write the page makes. A switch must never add one.
function writes(p) {
  const calls = [];
  p.on('request', r => {
    const u = new URL(r.url());
    if (u.pathname.startsWith('/api/v1/') && r.method() !== 'GET') calls.push({method: r.method(), path: u.pathname, body: r.postData()});
  });
  return calls;
}
// Flip one switch in Settings, then return to the chat.
async function setSwitch(p, id, on) {
  await p.locator('#settings-button').click();
  const box = p.locator(`#${id}`);
  if (on) await box.check(); else await box.uncheck();
  assert.equal(await p.evaluate(key => localStorage.getItem(key), `ferry.web.v1.${id}`), on ? null : 'false');
  await p.locator('#timeline-button').click(); await p.locator('#composer').waitFor();
}
async function reload(p, id, on) {
  await p.reload(); await p.locator('#composer').waitFor();
  assert.equal(await p.locator(`#${id}`).isChecked(), on, 'The switch survives a reload');
}
// The visible buttons of an open message or group menu, by accessible name.
const menuNames = actions => actions.locator('button:visible').evaluateAll(es => es.map(e => e.getAttribute('aria-label') || e.textContent.trim()));
async function messageMenu(p, row) {
  const actions = await openMessageActions(row), names = await menuNames(actions);
  await p.keyboard.press('Escape'); await actions.waitFor({state: 'hidden'});
  return names;
}
async function groupMenu(p, line) {
  await line.locator('summary').press('Shift+F10');
  const actions = p.getByRole('group', {name: 'Group actions'}); await actions.waitFor();
  const names = await menuNames(actions);
  await p.keyboard.press('Escape'); await actions.waitFor({state: 'detached'});
  return names;
}

test('Timeline features: one switch per feature in a fixed order, each described, on by default', async t => {
  const {page, errors} = await startFixture(t, null, null, options);
  // Settings saved before these switches existed: other keys are kept, the new ones read as on.
  await page.evaluate(() => { localStorage.setItem('ferry.web.v1.images', '"tap"'); localStorage.setItem('ferry.web.v1.group-files', 'false'); });
  await page.reload(); await page.locator('#composer').waitFor();
  await page.locator('#settings-button').click();
  const section = page.locator('section[aria-labelledby="features-title"]'); await section.waitFor();
  assert.equal(await section.locator('h3').innerText(), 'Timeline features');
  assert.deepEqual(await section.locator('.settings-checks input').evaluateAll(es => es.map(e => [e.id, e.parentElement.textContent, e.checked])),
    SWITCHES.map(([id, label]) => [id, label, true]));
  for (const [id] of SWITCHES) {
    const hint = page.locator(`#${id}-hint`);
    assert.equal(await page.locator(`#${id}`).getAttribute('aria-describedby'), `${id}-hint`);
    assert.ok(await hint.isVisible() && (await hint.innerText()).length > 20, id);
  }
  assert.equal(await page.locator('#images').inputValue(), 'tap');
  assert.equal(await page.locator('#group-files').isChecked(), false);
  // The play bar now sits with the others and still survives a reload.
  await page.locator('#play-bar').uncheck();
  await page.reload(); await page.locator('#composer').waitFor();
  assert.equal(await page.locator('#play-bar').isChecked(), false);
  await page.locator('#settings-button').click(); await page.locator('#play-bar').check();
  assert.equal(await page.evaluate(() => localStorage.getItem('ferry.web.v1.play-bar')), null);
  await section.scrollIntoViewIfNeeded();
  if (process.env.FERRY_SCREENSHOTS) {
    await page.locator('section[aria-labelledby="settings-timeline"]').screenshot({path: path.join(process.env.FERRY_SCREENSHOTS, 'timeline-features.png'), animations: 'disabled'});
    await page.setViewportSize({width: 390, height: 844});
    await section.screenshot({path: path.join(process.env.FERRY_SCREENSHOTS, 'timeline-features-narrow.png'), animations: 'disabled'});
  }
  assert.deepEqual(errors, []);
});

test('Favorites off hides stars, group items, result stars and the Favorites page; the server keeps the star', async t => {
  const {page, peer, errors} = await startFixture(t, null, null, options);
  await sendText(page, 'starred note');
  const row = article(page, 'starred note'), id = await row.getAttribute('data-message-id');
  const actions = await openMessageActions(row);
  await actions.getByRole('button', {name: 'Add to favorites', exact: true}).click();
  await row.locator('.favorite-action[aria-pressed="true"]').waitFor({state: 'attached'});
  await page.locator('#file').setInputFiles([txt('one.txt'), txt('two.txt')]); await page.locator('#send').click();
  const line = page.locator('#messages details.file-batch'); await line.waitFor();
  assert.ok((await messageMenu(page, row)).includes('Remove from favorites'));
  assert.ok((await groupMenu(page, line)).includes('Favorite group'));
  const calls = writes(page);

  await setSwitch(page, 'show-favorites', false);
  const hiddenEverywhere = async () => {
    assert.ok(await page.locator('#chat-favorites').isHidden(), 'No Favorites button');
    assert.ok(!(await messageMenu(page, row)).some(name => /favorites/.test(name)), 'No star in the message menu');
    assert.ok(!(await groupMenu(page, line)).some(name => /avorite/.test(name)), 'No star in the group menu');
  };
  await hiddenEverywhere();
  // The Favorites page cannot be opened, even by a stale control.
  await page.locator('#chat-favorites').evaluate(b => b.click());
  assert.ok(await page.locator('#favorites-page').isHidden() && await page.locator('#messages').isVisible());
  // Search results carry no star either.
  await openChatView(page, 'search');
  await page.locator('#search-query').fill('starred'); await page.locator('#search-submit').click();
  const hit = article(page, 'starred note', '#search-results'); await hit.waitFor();
  assert.equal(await hit.locator('.favorite-star').count(), 1);
  assert.ok(await hit.locator('.favorite-star').isHidden());
  await page.locator('#search-page .back-to-chat').click();
  // The star stays on the server, and other devices still see it.
  assert.ok((await ok(page, '/api/v1/messages?history=favorites&limit=50')).messages.some(m => m.id === id));
  assert.ok((await messageMenu(peer, article(peer, 'starred note'))).includes('Remove from favorites'));

  await reload(page, 'show-favorites', false);
  await hiddenEverywhere();
  await setSwitch(page, 'show-favorites', true);
  await page.locator('#chat-favorites').waitFor();
  assert.ok((await messageMenu(page, row)).includes('Remove from favorites'));
  assert.ok((await groupMenu(page, line)).includes('Favorite group'));
  await page.locator('#chat-favorites').click();
  await article(page, 'starred note', '#favorites-results').waitFor();
  assert.deepEqual(calls, [], 'Switching never writes to the server');
  assert.deepEqual(errors, []);
});

test('Tags off hides pills, Tags menus, the Tags page and the tag filter, and clears a tag filter in use', async t => {
  const {page, peer, errors} = await startFixture(t, null, null, options);
  const work = (await ok(page, '/api/v1/tags', 'POST', {name: 'Work', color: 'blue', scope: 'all'}, 201)).id;
  await sendText(page, 'tagged note'); await sendText(page, 'plain note');
  const [tagged, plain] = await Promise.all(['tagged note', 'plain note'].map(text => article(page, text).getAttribute('data-message-id')));
  await ok(page, '/api/v1/timelines/default/messages/tags', 'POST', {message_ids: [tagged], add: [work]});
  const pills = text => article(page, text).locator(':scope > .message-head > .message-tags');
  await pills('tagged note').filter({hasText: 'Work'}).waitFor();
  await page.locator('#file').setInputFiles([txt('one.txt'), txt('two.txt')]); await page.locator('#send').click();
  const line = page.locator('#messages details.file-batch'); await line.waitFor();
  await page.locator('#tags-button').waitFor();
  assert.ok((await messageMenu(page, article(page, 'plain note'))).includes('Tags'));
  assert.ok((await groupMenu(page, line)).includes('Tags'));
  // Filter by the tag, then turn tags off from another tab of this browser: the filter is cleared at once.
  await page.locator('#timeline-tag-filter').click();
  await page.locator('#timeline-tag-filter-menu').getByRole('menuitemcheckbox', {name: 'Work', exact: true}).click();
  await page.keyboard.press('Escape');
  await page.waitForFunction(() => document.querySelector('#timeline-filter-status').textContent === '1 shown, newest first.');
  const calls = writes(page);
  await page.evaluate(() => {
    localStorage.setItem('ferry.web.v1.show-tags', 'false');
    window.dispatchEvent(new StorageEvent('storage', {key: 'ferry.web.v1.show-tags', newValue: 'false', storageArea: localStorage}));
  });
  await page.locator('#timeline-filter-panel').waitFor({state: 'hidden'}); await page.locator('#messages').waitFor();
  const hiddenEverywhere = async () => {
    assert.ok(await page.locator('#timeline-tag-filter-control').isHidden(), 'No tag filter');
    assert.ok(await page.locator('#timeline-filter').isVisible(), 'The type filter stays');
    assert.ok(await page.locator('#tags-button').isHidden(), 'No Tags page in the sidebar');
    assert.ok(await pills('tagged note').isHidden(), 'No pills');
    assert.ok(!(await messageMenu(page, article(page, 'plain note'))).includes('Tags'), 'No Tags in the message menu');
    assert.ok(!(await groupMenu(page, line)).includes('Tags'), 'No Tags in the group menu');
  };
  await hiddenEverywhere();
  assert.equal(await page.locator('#show-tags').isChecked(), false);
  // Search offers no tag picker; the Tags page cannot be opened by a stale control.
  await openChatView(page, 'search');
  assert.ok(await page.locator('#search-tag-field').isHidden());
  await page.locator('#tags-button').evaluate(b => b.click());
  assert.ok(await page.locator('#tags-page').isHidden() && await page.locator('#messages').isVisible());
  // A peer tagging a message while tags are off breaks nothing here.
  await ok(peer, '/api/v1/timelines/default/messages/tags', 'POST', {message_ids: [plain], add: [work]});
  await sendText(peer, 'after the tag'); await article(page, 'after the tag').waitFor();
  assert.ok(await pills('plain note').isHidden());
  // The tags stay on the server.
  assert.deepEqual((await ok(page, '/api/v1/tags')).tags.map(tag => [tag.name, tag.count]), [['Work', 2]]);

  await reload(page, 'show-tags', false);
  await hiddenEverywhere();
  await setSwitch(page, 'show-tags', true);
  await pills('tagged note').filter({hasText: 'Work'}).waitFor();
  await pills('plain note').filter({hasText: 'Work'}).waitFor();
  assert.ok(await page.locator('#tags-button').isVisible() && await page.locator('#timeline-tag-filter-control').isVisible());
  assert.ok((await messageMenu(page, article(page, 'plain note'))).includes('Tags'));
  assert.ok((await groupMenu(page, line)).includes('Tags'));
  assert.deepEqual(calls, [], 'Switching never writes to the server');
  assert.deepEqual(errors, []);
});

test('Inline audio and video off leaves only the file card and its download; on brings the players back', async t => {
  const {page, errors} = await startFixture(t, null, null, options);
  for (const file of [{name: 'Harbor tone.wav', mimeType: 'audio/wav', buffer: Buffer.from('RIFF0000WAVE')},
    {name: 'Pier clip.mp4', mimeType: 'video/mp4', buffer: Buffer.from('not really a video')}]) {
    await page.locator('#file').setInputFiles([file]); await page.locator('#send').click();
    await article(page, file.name).waitFor();
  }
  const audio = article(page, 'Harbor tone.wav'), video = article(page, 'Pier clip.mp4');
  assert.equal(await audio.locator('ferry-media.audio-player').count(), 1);
  assert.equal(await video.locator('ferry-media.video-player').count(), 1);
  const calls = writes(page);

  await setSwitch(page, 'show-media-players', false);
  const plainFiles = async () => {
    for (const row of [audio, video]) {
      assert.equal(await row.locator('ferry-media').count(), 0, 'No inline player');
      assert.ok(await row.locator('button.file-card').isVisible());
      assert.ok((await messageMenu(page, row)).includes('Save file'));
    }
  };
  await plainFiles();
  const [download] = await Promise.all([page.waitForEvent('download'), audio.locator('button.file-card').click()]);
  assert.equal(download.suggestedFilename(), 'Harbor tone.wav');
  assert.equal(await download.failure(), null);
  await reload(page, 'show-media-players', false);
  await plainFiles();
  await setSwitch(page, 'show-media-players', true);
  await audio.locator('ferry-media.audio-player button.audio-toggle').waitFor();
  await video.locator('ferry-media.video-player').waitFor();
  assert.deepEqual(calls.filter(c => !c.path.endsWith('/link')), [], 'Only the download ticket was requested');
  assert.deepEqual(errors, []);
});

test('Expiring messages off hides the timer and sends without expiry; existing badges stay', async t => {
  const {page, peer, errors} = await startFixture(t, null, null, options);
  // A stored default would apply to every send; off must not send it.
  await page.evaluate(() => localStorage.setItem('ferry.web.v1.default-expiry', '86400'));
  await page.reload(); await page.locator('#composer').waitFor();
  assert.equal(await page.locator('#expiry-value').innerText(), '1d');
  await ok(peer, '/api/v1/messages/text', 'POST', {text: 'peer expiring', expires_in: 3600}, 201);
  const badge = article(page, 'peer expiring').locator('.expiry-badge'); await badge.waitFor();
  const calls = writes(page);

  await setSwitch(page, 'show-expiry', false);
  assert.ok(await page.locator('#expiry-picker').isHidden(), 'No expiry timer in the composer');
  assert.ok(await badge.isVisible(), 'A message that already expires keeps its badge');
  assert.deepEqual(calls, [], 'Switching never writes to the server');
  await sendText(page, 'sent while off');
  assert.deepEqual(JSON.parse(calls.findLast(c => c.path === '/api/v1/messages/text').body), {text: 'sent while off'});
  assert.equal(await article(page, 'sent while off').locator('.expiry-badge').count(), 0);
  // A peer's new expiring message still shows its badge here.
  await ok(peer, '/api/v1/messages/text', 'POST', {text: 'peer expiring again', expires_in: 3600}, 201);
  await article(page, 'peer expiring again').locator('.expiry-badge').waitFor();

  await reload(page, 'show-expiry', false);
  assert.ok(await page.locator('#expiry-picker').isHidden());
  await sendText(page, 'sent after reload');
  assert.deepEqual(JSON.parse(calls.findLast(c => c.path === '/api/v1/messages/text').body), {text: 'sent after reload'});
  await setSwitch(page, 'show-expiry', true);
  await page.locator('#expiry-button').waitFor();
  assert.equal(await page.locator('#expiry-value').innerText(), '1d', 'The stored default applies again');
  assert.deepEqual(errors, []);
});

test('Auto-cleanup off hides the More options item and the chat bar indicator; the server keeps the setting', async t => {
  const {page, errors} = await startFixture(t, null, null, options);
  await sendText(page, 'first message');
  await ok(page, '/api/v1/timelines/default/retention', 'PUT', {seconds: 86400, expected_seconds: 0});
  await page.reload(); await page.locator('#composer').waitFor();
  const indicator = page.locator('#chat-auto-cleanup');
  await indicator.filter({hasText: '1d'}).waitFor();
  const menuItems = async () => {
    await page.locator('#chat-more').click();
    const ids = await page.locator('#chat-more-menu [role="menuitem"]:not([hidden])').evaluateAll(es => es.map(e => e.id));
    await page.keyboard.press('Escape');
    return ids;
  };
  assert.ok((await menuItems()).includes('auto-cleanup'));
  const calls = writes(page);

  await setSwitch(page, 'show-auto-cleanup', false);
  assert.ok(await indicator.isHidden(), 'No chat bar indicator');
  assert.deepEqual(await menuItems(), ['select-messages', 'clear-history']);
  assert.equal((await ok(page, '/api/v1/timelines/default/retention')).retention_seconds, 86400, 'Auto-cleanup keeps running on the server');
  await reload(page, 'show-auto-cleanup', false);
  assert.ok(await indicator.isHidden());
  assert.ok(!(await menuItems()).includes('auto-cleanup'));
  await setSwitch(page, 'show-auto-cleanup', true);
  await indicator.filter({hasText: '1d'}).waitFor();
  assert.ok((await menuItems()).includes('auto-cleanup'));
  assert.deepEqual(calls, [], 'Switching never writes to the server');
  assert.deepEqual(errors, []);
});
