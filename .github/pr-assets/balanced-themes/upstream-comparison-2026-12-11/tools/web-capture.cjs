// Runs identical browser actions against separately built, immutable product sources.
// Capture-only harness: no styles, DOM content or production code are injected.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const path = require('node:path');
const crypto = require('node:crypto');
const {startFixture, sendText} = require('/tmp/ferry-visual/scripts/web-test-fixture.cjs');
const {clickChatAction, clickMessageAction} = require('/tmp/ferry-visual/internal/webui/test-actions.cjs');
test('upstream to final: extensive Light and Dark browser gallery', {timeout: 300000}, async t => {
  const {page, peer, errors} = await startFixture(t, null, null, {
    contextOptions: {colorScheme: 'light', reducedMotion: 'reduce', locale: 'en-US', timezoneId: 'UTC'}
  });
  page.setDefaultTimeout(12000);
  const out = process.env.FERRY_SCREENSHOTS;
  await fs.mkdir(out, {recursive:true});
  const draft = 'Keep this draft while changing theme.';
  const captures = [], checks = [];
  async function settled() {
    await page.evaluate(async () => {
      await document.fonts.ready;
      for (let i = 0; i < 3; i++) await new Promise(requestAnimationFrame);
    });
  }
  async function shot(theme, scene, label) {
    await settled();
    const overflow = await page.evaluate(() => document.documentElement.scrollWidth > innerWidth);
    assert.equal(overflow, false, theme + ' ' + scene + ': horizontal overflow');
    const file = theme + '-' + scene + '.png';
    const bytes = await page.screenshot({path:path.join(out, file), animations:'disabled'});
    const viewport = page.viewportSize();
    captures.push({path:file, phase:process.env.FERRY_PHASE, sourceSha:process.env.FERRY_SOURCE_SHA,
      platform:'web', scene, label, theme, viewport, width:bytes.readUInt32BE(16), height:bytes.readUInt32BE(20),
      sha256:crypto.createHash('sha256').update(bytes).digest('hex')});
    console.log('captured ' + file);
  }
  async function top(selector) {
    await page.locator(selector).evaluate(el => el.scrollIntoView({block:'start', behavior:'instant'}));
    await settled();
  }
  async function timeline() {
    await page.locator('#timeline-button').click();
    await page.locator('#text').waitFor();
  }
  async function settings() {
    await page.locator('#settings-button').click();
    await page.locator('#profile-name:enabled').waitFor();
  }
  async function drawer(open) {
    const toggle = page.locator('#sidebar-toggle');
    const expanded = await toggle.getAttribute('aria-expanded') === 'true';
    if (expanded !== open) await toggle.click();
    assert.equal(await toggle.getAttribute('aria-expanded'), String(open));
  }
  async function queue() {
    await page.locator('#file').setInputFiles([
      {name:'Crossing-notes.txt', mimeType:'text/plain', buffer:Buffer.from('Synthetic Ferry review notes.\n')},
      {name:'Reading-list.md', mimeType:'text/markdown', buffer:Buffer.from('# Reading list\nReview the next crossing.\n')}
    ]);
    await page.locator('#attachment-queue .file-chip').nth(1).waitFor();
  }
  async function clearQueue() {
    while (await page.locator('#attachment-queue .remove-file').count()) {
      await page.locator('#attachment-queue .remove-file').first().click();
    }
  }
  await sendText(peer, 'Shared from another device: notes and files stay together.');
  await sendText(page, 'Notes for the crossing\n\nA calm workspace for **text and files**. [Ferry guide](https://example.invalid/ferry)');
  const own = page.locator('#messages article.is-current-device').last();
  await clickMessageAction(own, 'Add to favorites');
  await page.keyboard.press('Escape');
  await page.locator('#tags-button').click();
  await page.locator('#tag-add').click();
  await page.locator('#tag-name').fill('Crossing');
  await page.locator('input[name="tag-color"][value="teal"]').check();
  await page.locator('#tag-save').click();
  await page.locator('#tag-editor').waitFor({state:'hidden'});
  await timeline();

  for (const theme of ['light','dark']) {
    await page.setViewportSize({width:1280, height:840});
    await drawer(true);
    await settings();
    await page.locator('#theme').selectOption(theme);
    await page.waitForFunction(mode => document.documentElement.dataset.theme === mode, theme);
    await timeline();
    await page.locator('#text').fill(draft);
    await page.locator('#text').evaluate(e => { window.reviewEditor = e; e.setSelectionRange(5,15); });
    await page.locator('#timeline-button').focus();
    await shot(theme, '01-timeline', 'Desktop timeline');
    await page.locator('#text').focus();
    await shot(theme, '02-composer-focus', 'Focused composer');
    const composer = await page.locator('#text').evaluate(e => ({
      draft:e.value, same:e===window.reviewEditor, focused:document.activeElement===e,
      border:getComputedStyle(e).borderTopWidth, background:getComputedStyle(e).backgroundColor
    }));
    assert.equal(composer.draft,draft); assert.equal(composer.same,true); assert.equal(composer.focused,true);
    await page.locator('#expiry-button').click();
    await shot(theme, '03-expiry-selection', 'Expiry menu and selected option');
    await page.locator('#expiry-button').click();
    await page.locator('#chat-more').click();
    await shot(theme, '04-action-menu', 'Timeline actions menu');
    await page.locator('#chat-more').click();
    await own.locator('.message-body').click({button:'right'});
    await shot(theme, '05-message-menu', 'Message context menu');
    await page.keyboard.press('Escape');
    await clickMessageAction(own, 'Edit');
    await own.locator('.message-editor textarea').waitFor();
    await shot(theme, '06-message-editor', 'Posted-text editor');
    await own.locator('.edit-cancel').click();
    await queue();
    await shot(theme, '07-queue', 'Two queued files');
    await clearQueue();
    await clickChatAction(page, '#select-messages');
    await own.locator('.recall-choice').check();
    await shot(theme, '08-selection', 'Selected message');
    await page.locator('#selection-actions').click();
    await shot(theme, '09-selection-actions', 'Selected message actions');
    await page.keyboard.press('Escape');
    await page.locator('#recall-selected').click();
    await page.locator('#app-confirm-dialog').waitFor();
    await shot(theme, '10-delete-confirmation', 'Delete confirmation');
    await page.locator('#app-confirm-cancel').click();
    await page.locator('#cancel-selection').click();
    await page.locator('#timeline-filter').click();
    await shot(theme, '11-filter-menu', 'Content filter menu');
    await page.keyboard.press('Escape');
    await page.locator('#timeline-manage').click();
    await page.locator('#timeline-menu').waitFor();
    await shot(theme, '12-timeline-management', 'Manage timelines');
    await page.locator('#timeline-new').click();
    await page.locator('#timeline-name').fill('Weekend');
    await shot(theme, '13-new-timeline', 'Create timeline dialog');
    await page.locator('#timeline-picker-close').click();
    await page.keyboard.press('Escape');
    await page.locator('#chat-search').click();
    await page.locator('#search-query').fill('crossing');
    await page.locator('#search-submit').click();
    await page.locator('#search-results article').waitFor();
    await shot(theme, '14-search', 'Search results');
    await timeline();
    await page.locator('#chat-favorites').click();
    await page.locator('#favorites-results article').waitFor();
    await shot(theme, '15-favorites', 'Shared favorites');
    await page.locator('#tags-button').click();
    await page.locator('#tags-shared .tag-list li').waitFor();
    await shot(theme, '16-tags', 'Tag management');
    await page.locator('#tag-add').click();
    await page.locator('#tag-name').fill('Weekend');
    await shot(theme, '17-tag-dialog', 'Tag name and color dialog');
    await page.locator('#tag-editor-cancel').click();
    await page.locator('#device-button').click();
    await page.locator('#device-list .device-row').first().waitFor();
    await shot(theme, '18-devices', 'Devices and connection instructions');
    await page.locator('#export-button').click();
    await page.locator('#export-page').waitFor();
    await shot(theme, '19-export', 'Export choices');
    await settings();
    await top('#settings-title');
    await shot(theme, '20-settings-profile', 'Settings and profile');
    await top('#device-preferences');
    await shot(theme, '21-settings-appearance', 'Appearance and preview');
    await page.locator('#theme').focus();
    await shot(theme, '22-field-focus', 'Focused appearance control');
    await top('#settings-timeline');
    await shot(theme, '23-settings-content', 'Timeline content settings');
    await top('#file-limit-settings');
    await shot(theme, '24-settings-limits', 'File and image limits');
    await top('#features-title');
    await shot(theme, '25-settings-features', 'Feature preferences');
    await top('#composer-title');
    await shot(theme, '26-settings-writing', 'Writing and notification preferences');
    await top('#settings-access');
    await shot(theme, '27-settings-access', 'Access settings');
    await top('#integrations-title');
    await shot(theme, '28-settings-integrations', 'Integration settings');
    await page.locator('#manage-integrations').click();
    await page.locator('#integration-dialog').waitFor();
    await shot(theme, '29-token-dialog', 'API token management dialog');
    await page.locator('#integration-close').click();
    await timeline();
    await page.setViewportSize({width:390, height:844});
    await drawer(false);
    await page.locator('#text').evaluate(e => e.blur());
    await shot(theme, '30-mobile-timeline', 'Mobile timeline');
    await drawer(true);
    assert.equal(await page.locator('.sidebar-brand').isVisible(),true);
    await shot(theme, '31-mobile-menu', 'Mobile navigation open');
    await drawer(false);
    assert.equal(await page.locator('.sidebar-brand').isVisible(),false);
    await page.locator('#text').focus();
    await shot(theme, '32-mobile-composer-focus', 'Mobile focused composer');
    await queue();
    await shot(theme, '33-mobile-queue', 'Mobile queued files');
    await clearQueue();
    await page.locator('#chat-more').click();
    await shot(theme, '34-mobile-action-menu', 'Mobile timeline actions');
    await page.keyboard.press('Escape');
    await page.locator('#timeline-filter').click();
    await shot(theme, '35-mobile-filter-menu', 'Mobile content filter');
    await page.keyboard.press('Escape');
    await page.locator('#settings-button').click();
    await top('#settings-title');
    await shot(theme, '36-mobile-settings', 'Mobile settings');
    await drawer(true);
    await shot(theme, '37-mobile-settings-menu', 'Mobile selected Settings navigation');
    await drawer(false);
    await page.locator('#tags-button').click();
    await page.locator('#tag-add').click();
    await page.locator('#tag-name').fill('Weekend');
    await shot(theme, '38-mobile-tag-dialog', 'Mobile tag dialog');
    await page.locator('#tag-editor-cancel').click();
    await timeline();
    await page.setViewportSize({width:320,height:760});
    await shot(theme, '39-narrow-timeline', '320 px timeline');
    await drawer(true);
    await shot(theme, '40-narrow-menu', '320 px navigation open');
    await drawer(false);
    assert.equal(await page.locator('#text').inputValue(),draft);
    const sameEditor = await page.locator('#text').evaluate(e => e===window.reviewEditor);
    assert.equal(sameEditor,true);
    checks.push({theme,composer,sameEditor,drawerBrandVisibleOnlyWhenExpanded:true});
  }
  assert.deepEqual(errors,[]);
  await fs.writeFile(path.join(out,'capture-receipt.json'),JSON.stringify({
    method:'Chromium; real local Go server; unmodified production assets; synthetic content',
    sourceSha:process.env.FERRY_SOURCE_SHA, phase:process.env.FERRY_PHASE,
    harnessSha256:crypto.createHash('sha256').update(await fs.readFile(__filename)).digest('hex'),
    captures, checks, pageErrors:errors, physicalDeviceAcceptance:false
  },null,2)+'\n');
});
