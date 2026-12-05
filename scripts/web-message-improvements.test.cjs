// Current packaged server + real browser. Publisher metadata stays inside this fixture.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {startFixture, sendText, enableLinkPreviews} = require('./web-test-fixture.cjs');
const {clickMessageAction} = require('../internal/webui/test-actions.cjs');
const row = (page, text) => page.locator('#messages article.message').filter({hasText:text});
async function openEditHistory(page, message) {
  assert.equal(await message.locator('.history-action').count(), 0, 'History stays inside the editor without a separate message action');
  await clickMessageAction(message, 'Edit');
  await page.locator('.edit-history summary').click();
}
async function api(page, path, method = 'GET', body) {
  return page.evaluate(async ({path, method, body}) => {
    const response = await fetch(path, {method, headers:{Authorization:'Bearer ' + localStorage.getItem('ferry_device_token'),
      ...(body ? {'Content-Type':'application/json'} : {})}, ...(body ? {body:JSON.stringify(body)} : {})});
    return {status:response.status, body:await response.json()};
  }, {path, method, body});
}

test('preview title opens the original; cancellation preserves it; Save dismisses it across peers, reload and restored text', async t => {
  const url = 'https://github.com/max1874/ferry/issues/5', title = 'Merging my changes from downstream';
  const {page, peer, errors} = await startFixture(t, undefined, route => route.fulfill({json:{title, description:'A shared notebook for all your devices.'}}));
  await enableLinkPreviews(page);
  await sendText(page, url);
  await row(page,url).locator('ferry-link-preview strong a').waitFor();
  assert.equal(await row(page,url).locator('ferry-link-preview strong a').getAttribute('href'), url);
  assert.equal(await row(page,url).locator('ferry-link-preview strong a').getAttribute('rel'), 'noopener noreferrer');
  await clickMessageAction(row(page,url), 'Edit');
  await page.locator('.edit-preview-remove').click();
  assert.equal(await page.locator('.edit-preview').count(), 0);
  await page.locator('.edit-cancel').click();
  assert.equal(await row(page,url).locator('ferry-link-preview').count(), 1, 'Cancel does not dismiss the stored preview');

  await clickMessageAction(row(page,url), 'Edit');
  const dimensions = await page.locator('.edit-text').evaluate(e => ({max:getComputedStyle(e).maxHeight, viewport:innerHeight}));
  assert.equal(Number.parseFloat(dimensions.max), dimensions.viewport * 1.5);
  await page.locator('.edit-preview-remove').click();
  await page.locator('.edit-save:enabled').click();
  await page.locator('.message-editor').waitFor({state:'detached'});
  await page.waitForFunction(() => !document.querySelector('#messages ferry-link-preview'));
  await row(peer,url).waitFor();
  await peer.waitForFunction(() => [...document.querySelectorAll('#messages article.message')].some(a => a.querySelector('.edited-by')?.textContent.includes('Edited')));
  await page.reload();
  await row(page,url).waitFor();
  assert.equal(await row(page,url).locator('ferry-link-preview').count(), 0);

  const changed = url + '\nSaved for the weekend.';
  await clickMessageAction(row(page,url), 'Edit');
  await page.locator('.edit-text').fill(changed);
  await page.locator('.edit-save').click();
  await page.locator('.message-editor').waitFor({state:'detached'});
  await openEditHistory(page, row(page,url));
  const old = page.locator('.edit-history-list li').filter({has:page.locator('pre').filter({hasText:new RegExp('^' + url.replace(/[.*+?^$()|[\]\\]/g, '\\$&') + '$')})}).last();
  await old.getByRole('button', {name:'Restore to editor'}).click();
  assert.equal(await page.locator('.edit-text').inputValue(), url);
  assert.equal(await row(page,url).locator('.message-body > .message-text').innerText(), changed, 'Restore changes only the draft');
  await page.locator('.edit-save').click();
  await page.locator('.message-editor').waitFor({state:'detached'});
  assert.equal(await row(page,url).locator('.message-body > .message-text').innerText(), url);
  assert.equal(await row(page,url).locator('ferry-link-preview').count(), 0, 'Restoring text never restores a dismissed preview');
  assert.deepEqual(errors, []);
});

test('Forward appears with another timeline, copies only to its chosen destination and keeps the current draft', async t => {
  const {page, errors} = await startFixture(t);
  const original = 'Take this note to the project timeline.';
  await sendText(page, original);
  assert.equal(await row(page,original).locator('.forward-action').isHidden(), true);
  const created = await api(page, '/api/v1/timelines', 'POST', {name:'Weekend plans'});
  assert.equal(created.status, 201);
  await page.evaluate(() => timelines.refresh(true));
  await page.locator('#text').fill('Keep this unsent draft.');
  await clickMessageAction(row(page,original), 'Forward');
  assert.deepEqual(await page.locator('#forward-timeline option').evaluateAll(options => options.map(o=>o.value)), [created.body.id]);
  await page.locator('#forward-send:enabled').click();
  await page.locator('#forward-dialog').waitFor({state:'hidden'});
  assert.equal(await page.locator('#text').inputValue(), 'Keep this unsent draft.');
  assert.equal(await row(page,original).count(), 1);
  const destination = await api(page, '/api/v1/timelines/' + created.body.id + '/messages?history=timeline&limit=50');
  assert.equal(destination.status, 200);
  assert.deepEqual(destination.body.messages.map(m=>m.text), [original]);
  assert.deepEqual(errors, []);
});

test('theme is resolved before the application script loads, including saved overrides', async t => {
  const {page, errors} = await startFixture(t);
  for (const {os, saved, expected} of [
    {os:'dark', saved:null, expected:'dark'},
    {os:'light', saved:'dark', expected:'dark'},
    {os:'dark', saved:'light', expected:'light'},
    {os:'light', saved:null, expected:'light'},
  ]) {
    await page.emulateMedia({colorScheme:os});
    await page.evaluate(saved => {
      if (saved === null) localStorage.removeItem('ferry.web.v1.theme');
      else localStorage.setItem('ferry.web.v1.theme', JSON.stringify(saved));
    }, saved);
    let release, continued;
    const blocked = new Promise(resolve => { release = resolve; });
    const handled = new Promise(resolve => { continued = resolve; });
    await page.route('**/app.js', async route => { await blocked; await route.continue(); continued(); });
    await page.goto(page.url(), {waitUntil:'commit'});
    await page.waitForFunction(expected => document.documentElement.dataset.theme === expected, expected);
    await page.waitForFunction(expected => getComputedStyle(document.documentElement).backgroundColor === (expected === 'dark' ? 'rgb(5, 5, 5)' : 'rgb(255, 255, 255)'), expected);
    const actual = await page.evaluate(() => ({
      theme:document.documentElement.dataset.theme,
      scheme:document.querySelector('meta[name="color-scheme"]').content,
      chrome:document.querySelector('meta[name="theme-color"]').content,
    }));
    assert.deepEqual(actual, {theme:expected, scheme:expected, chrome:expected === 'dark' ? '#050505' : '#ffffff'});
    release();
    await handled;
    await page.unroute('**/app.js');
    await page.waitForLoadState('load');
  }
  assert.deepEqual(errors, []);
});

test('dismissing a repository preview hides equivalent tokens while a distinct page keeps its own preview', async t => {
  const original = 'https://github.com/Example/notes', variant = 'https://github.com/example/notes/?tab=readme';
  const distinct = 'https://github.com/example/notes/issues/5';
  const raw = [original,variant,distinct].join('\n');
  const {page, errors} = await startFixture(t, undefined, route => route.fulfill({json:{title:'Project notes',description:'Keep useful project material together.'}}));
  await enableLinkPreviews(page);
  await sendText(page, raw);
  await row(page,original).locator('ferry-link-preview strong').first().waitFor();
  assert.equal(await row(page,original).locator('ferry-link-preview').count(), 2);
  await clickMessageAction(row(page,original), 'Edit');
  await page.getByRole('button', {name:'Remove preview for ' + original, exact:true}).click();
  assert.equal(await page.locator('.edit-preview').count(), 1);
  await page.locator('.edit-save').click();
  await page.locator('.message-editor').waitFor({state:'detached'});
  await page.reload();
  await row(page,original).waitFor();
  assert.equal(await row(page,original).locator('ferry-link-preview').count(), 1);
  await row(page,original).locator('ferry-link-preview strong a').waitFor();
  assert.equal(await row(page,original).locator('ferry-link-preview strong a').getAttribute('href'), distinct);
  assert.deepEqual(errors, []);
});

test('a failed or late history read cannot replace a draft or publish a restored version', async t => {
  const {page, errors} = await startFixture(t);
  await sendText(page, 'First saved note');
  await sendText(page, 'Second saved note');
  const firstID = await row(page,'First saved note').getAttribute('data-message-id');
  const path = '**/messages/' + firstID + '/text-history?*';
  await page.route(path, route => route.fulfill({status:404, json:{error:{code:'not_found',message:'History unavailable'}}}));
  await openEditHistory(page, row(page,'First saved note'));
  await page.locator('.edit-history .edit-status').filter({hasText:'Could not read edit history'}).waitFor();
  await page.locator('.edit-text').fill('My unsaved first draft');
  assert.equal(await page.locator('.edit-save').isEnabled(), true, 'History failure does not block an ordinary edit');
  await page.locator('.edit-cancel').click();
  await page.unroute(path);
  let release, reached;
  const held = new Promise(resolve => { release = resolve; });
  const started = new Promise(resolve => { reached = resolve; });
  await page.route(path, async route => {
    reached();
    await held;
    await route.fulfill({json:{message_id:firstID,current_edit_sequence:0,
      revisions:[{edit_sequence:0,text:'First saved note',edited_by:'Device'}],has_more:false,next_before:0}}).catch(()=>{});
  });
  await openEditHistory(page, row(page,'First saved note'));
  await started;
  await page.locator('.edit-cancel').click();
  await clickMessageAction(row(page,'Second saved note'), 'Edit');
  await page.locator('.edit-text').fill('My second draft stays here');
  release();
  await page.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))));
  assert.equal(await page.locator('.edit-text').inputValue(), 'My second draft stays here');
  assert.equal(await page.locator('.edit-history-list li').count(), 0);
  const history = await api(page, '/api/v1/messages/' + firstID + '/text-history');
  assert.equal(history.body.revisions[0].text, 'First saved note');
  assert.deepEqual(errors, []);
});
