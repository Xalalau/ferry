// Run: go build -o /tmp/ferry-test ./cmd/ferry && FERRY_BIN=/tmp/ferry-test node --test --test-concurrency=1 scripts/web-sidebar.test.cjs
// Requires an installed Playwright-compatible Chromium driver and its browser
// (FERRY_BROWSER_DRIVER and FERRY_CHROMIUM override them). No live Ferry data is used.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const { spawn } = require('node:child_process');
const { once } = require('node:events');
const { mkdtemp, rm } = require('node:fs/promises');
const { createServer } = require('node:net');
const { tmpdir } = require('node:os');
const path = require('node:path');
const { setTimeout: delay } = require('node:timers/promises');
const { chromium } = require(process.env.FERRY_BROWSER_DRIVER || 'playwright');

const NOTICE = 'Your data stays on this Ferry server.';
const { decideConfirmation } = require('../internal/webui/confirmation-test.cjs');

async function startFixture(t) {
  const dir = await mkdtemp(path.join(tmpdir(), 'ferry-web-test-'));
  let browser, server, stopped;
  t.after(async () => {
    try { await browser?.close(); } finally {
      try { if (server?.pid) { server.kill(); await stopped; } }
      finally { await rm(dir, { recursive: true, force: true }); }
    }
  });
  const probe = createServer();
  await new Promise(resolve => probe.listen(0, '127.0.0.1', resolve));
  const address = `127.0.0.1:${probe.address().port}`;
  await new Promise(resolve => probe.close(resolve));
  const url = `http://${address}`;
  server = spawn(path.resolve(process.env.FERRY_BIN || './ferry-test'), ['-listen', address, '-data-dir', dir], {stdio: 'inherit'});
  await once(server, 'spawn');
  stopped = once(server, 'exit');
  for (let attempt = 0; ; attempt++) {
    if (server.exitCode !== null) throw new Error('Test server exited');
    try { if ((await fetch(`${url}/api/v1/access`)).ok) break; } catch { /* starting */ }
    if (attempt > 100) throw new Error('Test server did not start');
    await delay(50);
  }
  browser = await chromium.launch({headless: true, executablePath: process.env.FERRY_CHROMIUM});
  const errors = [];
  async function open(context) {
    const page = await context.newPage();
    page.on('pageerror', error => errors.push(error.message));
    await page.goto(url);
    await page.locator('#composer').waitFor();
    return page;
  }
  async function join(contextOptions = {}) {
    const context = await browser.newContext({viewport: {width: 1280, height: 840}, ...contextOptions});
    return open(context);
  }
  return { join, open, errors };
}

// Sidebar rail/overlay, short-screen reachability, shared access and local-lock
// journeys are consolidated in web-chat.test.cjs and settings.test.cjs. Keep
// these additional delayed-read and profile-sync regressions against the fork.

test('tab switches retain a draft and pagehide guards stale reads before the next unlock', async t => {
  const {join, errors} = await startFixture(t);
  const page = await join(), password = 'background-opening';
  async function background(hidden) {
    await page.evaluate(hidden => {
      Object.defineProperty(document, 'hidden', {value: hidden, configurable: true});
      document.dispatchEvent(new Event('visibilitychange'));
    }, hidden);
  }
  async function transition(type) {
    await page.evaluate(type => window.dispatchEvent(new PageTransitionEvent(type, {persisted: true})), type);
  }
  let sessions = 0;
  page.on('request', request => { if (new URL(request.url()).pathname === '/api/v1/session') sessions++; });
  await page.locator('#text').fill('Keep this draft without a local password');
  await background(true);
  assert.ok(await page.locator('#app-shell').evaluate(el => !el.hidden));
  await background(false);
  assert.equal(await page.locator('#text').inputValue(), 'Keep this draft without a local password');
  assert.equal(sessions, 0, 'Hiding without a password must not reset the server session');
  await page.locator('#settings-button').click();
  await page.locator('#lock-new').fill(password); await page.locator('#lock-save').click();
  await page.locator('#lock-status').filter({hasText: 'Local password saved.'}).waitFor();
  await page.locator('#timeline-button').click();
  const token = await page.evaluate(() => localStorage.getItem('ferry_device_token'));
  // Hold responses even after their signal aborts, including after a new
  // session starts. PNG previews read the bounded original file bytes; HEIC
  // may use /preview. A cancellation alone is not sufficient to guard the UI.
  await page.evaluate(() => {
    window.held = [];
    window.realFetch = window.fetch.bind(window);
    window.holdRequests = true;
    window.fetch = (url, options = {}) => {
      const pathname = new URL(url, location.href).pathname;
      if (window.holdRequests && (pathname === '/api/v1/messages' || pathname === '/api/v1/messages/file' ||
          pathname.startsWith('/api/v1/files/') || pathname === '/api/v1/session')) {
        return new Promise(resolve => {
          const entry = {pathname, signal: options.signal, settled: false};
          entry.resolve = response => { entry.settled = true; resolve(response); };
          window.held.push(entry);
        });
      }
      return window.realFetch(url, options);
    };
  });
  await page.waitForFunction(() => window.held.some(value => value.pathname === '/api/v1/messages'));
  await page.evaluate(() => window.held.find(value => value.pathname === '/api/v1/messages').resolve(Response.json({
    messages: [{id: 'a'.repeat(32), sequence: 1, kind: 'file', sender_name: 'Other device', sender_kind: 'browser',
      created_at: new Date().toISOString(), file: {name: 'photo.png', size: 1, media_type: 'image/png', download_url: '/api/v1/files/' + 'a'.repeat(32)}}],
    next_cursor: 1, retracted_ids: [], next_retraction_cursor: 0,
    edited_messages: [], next_edit_cursor: 0, favorite_changes: [], next_favorite_cursor: 0,
    has_more: false, next_before: 0,
  })));
  await page.waitForFunction(() => window.held.some(value => value.pathname.startsWith('/api/v1/files/')));
  await page.waitForFunction(() => window.held.filter(value => value.pathname === '/api/v1/messages').length >= 2);
  await background(true);
  assert.ok(await page.locator('#app-shell').evaluate(el => !el.hidden));
  const count = await page.evaluate(() => window.held.length);
  await delay(1700);
  assert.equal(await page.evaluate(() => window.held.length), count, 'Polling stays suspended while hidden');
  await background(false);
  assert.ok(await page.locator('#local-gate').evaluate(el => el.hidden));
  assert.equal(sessions, 0, 'Returning to an unlocked tab must not reset the server session');

  await transition('pagehide');
  assert.ok(await page.locator('#app-shell').evaluate(el => el.hidden));
  // Completed page requests release their owner links. Only requests still
  // pending at pagehide must be aborted; late responses remain guarded below.
  const pending = await page.evaluate(() => window.held.filter(value => !value.settled)
    .map(value => ({pathname: value.pathname, aborted: value.signal.aborted})));
  assert.ok(pending.some(value => value.pathname === '/api/v1/messages'));
  assert.ok(pending.some(value => value.pathname.startsWith('/api/v1/files/')));
  assert.ok(pending.every(value => value.aborted), JSON.stringify(pending));
  await page.evaluate(() => {
    for (const value of window.held) value.resolve(Response.json({
      id: 'late-upload', messages: [{id: 'late-text', sequence: 2, kind: 'text', text: 'Must not repaint', sender_name: 'Other device', created_at: new Date().toISOString()}],
      next_cursor: 2, retracted_ids: [], next_retraction_cursor: 0,
      edited_messages: [], next_edit_cursor: 0, favorite_changes: [], next_favorite_cursor: 0,
      has_more: false, next_before: 0,
    }));
  });
  assert.equal(await page.locator('#messages article').count(), 0);
  assert.equal(await page.locator('#attachment-queue .file-chip').count(), 0, 'A closed local session discards its draft queue');
  await transition('pageshow'); await page.locator('#local-gate').waitFor();
  async function unlock() {
    await page.locator('#unlock-password').fill(password); await page.locator('#unlock-form button').click();
    // The held Session response keeps every child view hidden, so the shell
    // has no layout box yet. Verify the local gate separately; the composer
    // must become visible only after the current Session is released below.
    await page.waitForFunction(() => {
      const shell = document.querySelector('#app-shell');
      return document.querySelector('#local-gate').hidden && !shell.hidden;
    });
    assert.ok(!await page.locator('#composer').isVisible(), 'The composer waits for the current server session');
  }
  await unlock();
  await page.waitForFunction(() => window.held.filter(value => value.pathname === '/api/v1/session').length === 1);
  await transition('pagehide'); await transition('pageshow'); await page.locator('#local-gate').waitFor();
  await unlock();
  await page.waitForFunction(() => window.held.filter(value => value.pathname === '/api/v1/session').length === 2);
  await page.evaluate(async () => {
    const [old, current] = window.held.filter(value => value.pathname === '/api/v1/session');
    if (!old.signal.aborted || current.signal.aborted) throw new Error('Session cancellation did not follow the gate');
    old.resolve(Response.json({device: {id: 'stale-device', name: 'Stale'}, max_file_bytes: 1}));
    window.holdRequests = false;
    current.resolve(await window.realFetch('/api/v1/session', {headers: {Authorization: `Bearer ${localStorage.getItem('ferry_device_token')}`}}));
  });
  await page.locator('#composer').waitFor();
  assert.equal(await page.locator('#messages article').count(), 0, 'Neither stale feed nor stale session is rendered');
  assert.equal(await page.locator('#attachment-queue .file-chip').count(), 0);
  assert.equal(await page.evaluate(() => localStorage.getItem('ferry_device_token')), token);
  assert.deepEqual(errors, []);
});

test('local profiles autosave the latest edit, survive sync failures and expand their saved photo', async t => {
  const {join, errors} = await startFixture(t);
  const page = await join();
  // This fork shares its saved local profile as the device's current profile.
  const id = await page.evaluate(async () => {
    localStorage.setItem('ferry.web.v1.profile-name', JSON.stringify('Existing profile'));
    const headers = {Authorization: `Bearer ${localStorage.getItem('ferry_device_token')}`};
    return (await (await fetch('/api/v1/session', {headers})).json()).device.id;
  });
  await page.reload();
  await page.locator('#sidebar-name').filter({hasText: 'Existing profile'}).waitFor();
  assert.equal(await page.evaluate(() => localStorage.getItem('ferry.web.v1.profile-name')), '"Existing profile"');
  await page.locator('#profile-button').click();
  const name = page.locator('#profile-name');
  assert.equal(await name.inputValue(), 'Existing profile');
  assert.equal(await page.locator('#save-profile-name').count(), 0);

  const nameRoute = `**/api/v1/devices/${id}/name`;
  let release;
  const held = new Promise(resolve => { release = resolve; });
  let captured = false;
  await page.route(nameRoute, async route => {
    if (route.request().method() !== 'PUT' || captured) return route.continue();
    captured = true;
    const response = await route.fetch();
    await held;
    await route.fulfill({response});
  });
  const nameSaved = value => page.waitForResponse(response => response.url().endsWith(`/devices/${id}/name`) &&
    response.request().method() === 'PUT' && response.request().postDataJSON().name === value && response.ok());
  try {
    const earlierSent = page.waitForRequest(request => request.url().endsWith(`/devices/${id}/name`) && request.method() === 'PUT');
    await name.fill('Earlier draft');
    await earlierSent;
    const latestSaved = nameSaved('Latest name');
    await name.fill('Latest name');
    assert.equal(await page.evaluate(() => localStorage.getItem('ferry.web.v1.profile-name')), '"Latest name"');
    assert.equal(await page.locator('#sidebar-name').innerText(), 'Latest name');
    assert.equal(await name.isEnabled(), true, 'The local name remains editable while an earlier server reply is delayed');
    release();
    await latestSaved;
    assert.equal(await name.inputValue(), 'Latest name', 'The older receipt must not replace a newer local edit');
  } finally { release(); }
  await page.unroute(nameRoute);

  await page.route(nameRoute, route => route.request().method() === 'PUT' ? route.fulfill({
    status: 500, contentType: 'application/json', body: JSON.stringify({error: {code: 'test_failure', message: 'Profile sync unavailable'}}),
  }) : route.continue());
  await name.fill('Kept locally');
  await page.locator('#preferences-status').filter({hasText: 'Profile sync unavailable'}).waitFor();
  assert.equal(await name.inputValue(), 'Kept locally');
  assert.equal(await page.locator('#sidebar-name').innerText(), 'Kept locally');
  assert.equal(await page.evaluate(() => localStorage.getItem('ferry.web.v1.profile-name')), '"Kept locally"');
  await page.unroute(nameRoute);
  const retried = nameSaved('Kept locally');
  // Reopening the connection retries the saved local profile, without rewriting the draft.
  await page.reload();
  await page.locator('#profile-button').click();
  await retried;

  // The normal crop produces the local raster; sharing it does not change the
  // picture inspected by the user, and Close restores the preview button's focus.
  const png = await page.evaluate(() => {
    const canvas = document.createElement('canvas'); canvas.width = 256; canvas.height = 192;
    const drawing = canvas.getContext('2d'); drawing.fillStyle = '#236fbb'; drawing.fillRect(0, 0, 256, 192);
    return canvas.toDataURL('image/png').split(',')[1];
  });
  await page.locator('#profile-photo').setInputFiles({name: 'profile.png', mimeType: 'image/png', buffer: Buffer.from(png, 'base64')});
  await page.locator('#photo-editor').waitFor();
  const photoSaved = page.waitForResponse(response => response.url().endsWith(`/devices/${id}/photo`) && response.request().method() === 'PUT' && response.ok());
  await page.locator('#crop-save').click();
  await photoSaved;
  await page.locator('#photo-editor').waitFor({state: 'hidden'});
  const photo = await page.evaluate(() => JSON.parse(localStorage.getItem('ferry.web.v1.profile-photo')));
  assert.ok(photo.startsWith('data:image/png;base64,'));
  assert.equal(await page.locator('#sidebar-photo').getAttribute('src'), photo);
  await page.locator('#expand-profile-photo').click();
  const viewer = page.locator('.profile-viewer');
  await viewer.waitFor();
  assert.equal(await viewer.locator('img').getAttribute('src'), photo);
  await viewer.getByRole('button', {name: 'Close', exact: true}).click();
  await viewer.waitFor({state: 'detached'});
  assert.ok(await page.locator('#expand-profile-photo').evaluate(element => element === document.activeElement));

  await page.reload();
  await page.locator('#sidebar-name').filter({hasText: 'Kept locally'}).waitFor();
  assert.equal(await page.locator('#sidebar-photo').getAttribute('src'), photo);
  await page.locator('#profile-button').click();
  assert.equal(await name.inputValue(), 'Kept locally');
  assert.equal(await page.locator('#profile-preview').getAttribute('src'), photo);
  assert.deepEqual(errors, []);
});
