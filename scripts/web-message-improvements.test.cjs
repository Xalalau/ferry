// Current packaged server + real browser. Publisher metadata stays inside this fixture.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {startFixture, sendText, enableLinkPreviews} = require('./web-test-fixture.cjs');
const {clickMessageAction} = require('../internal/webui/test-actions.cjs');
const row = (page, text) => page.locator('#messages article.message').filter({hasText:text});
async function api(page, path, method = 'GET', body) {
  return page.evaluate(async ({path, method, body}) => {
    const response = await fetch(path, {method, headers:{Authorization:'Bearer ' + localStorage.getItem('ferry_device_token'),
      ...(body ? {'Content-Type':'application/json'} : {})}, ...(body ? {body:JSON.stringify(body)} : {})});
    return {status:response.status, body:await response.json()};
  }, {path, method, body});
}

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
