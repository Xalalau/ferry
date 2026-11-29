// Upload progress and Cancel in an ordinary timeline, against the packaged server (FERRY_BIN).
// node --test scripts/web-upload.test.cjs
const {test} = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const {startFixture} = require('./web-test-fixture.cjs');

const MIB = 1024 * 1024;
const file = (name, size) => ({name, mimeType: 'application/octet-stream', buffer: Buffer.alloc(size, 7)});
const article = (p, text) => p.locator('#messages article.message').filter({hasText: text});
const queued = p => p.locator('#attachment-queue .file-name').allTextContents();

test('a file send shows its progress and can be cancelled; the rest stays queued for another Send', async t => {
  const {page, errors} = await startFixture(t);
  // Hold the second upload so the bar can be read and cancelled mid-send. The held request never
  // reaches the server, as when a cancelled upload's connection closes before its body is complete.
  let uploads = 0, release = () => {};
  await page.route('**/api/v1/messages/file', async route => {
    if (++uploads !== 2) return route.continue();
    await new Promise(resolve => { release = resolve; });
    try { await route.abort(); } catch { /* The page already cancelled this request. */ }
  });
  await page.locator('#file').setInputFiles([file('first.bin', MIB), file('second.bin', 3 * MIB), file('third.bin', 1024)]);
  assert.deepEqual(await queued(page), ['first.bin', 'second.bin', 'third.bin']);
  const box = page.locator('#send-progress'), label = page.locator('#send-progress-label'), cancel = page.locator('#send-cancel');
  assert.ok(await box.isHidden());
  await page.locator('#send').click();
  await label.filter({hasText: 'Sending 2 of 3: second.bin'}).waitFor();
  // The first file is confirmed: its bytes count toward the whole queue, and the bar says so.
  const value = await page.locator('#send-progress-bar').evaluate(bar => bar.value);
  assert.ok(value >= MIB / (4 * MIB + 1024) - 0.01 && value <= 1, `bar at ${value}`);
  assert.match(await page.locator('#send-progress-percent').innerText(), /^\d{1,3}%$/);
  assert.equal(await page.locator('#status').innerText(), '', 'No bare Sending text beside the bar');
  assert.ok(await page.locator('#send').isDisabled());
  if (process.env.FERRY_SCREENSHOTS) await page.screenshot({path: path.join(process.env.FERRY_SCREENSHOTS, 'upload-progress.png')});
  await cancel.click();
  await box.waitFor({state: 'hidden'});
  assert.match(await page.locator('#status').innerText(), /^Sending cancelled\. Sent 1 of 3; 2 still queued\./);
  assert.deepEqual(await queued(page), ['second.bin', 'third.bin']);
  release();
  await article(page, 'first.bin').waitFor();
  assert.equal(await article(page, 'second.bin').count(), 0, 'The cancelled file was not posted');
  // The same queue goes out with another explicit Send.
  assert.ok(await page.locator('#send').isEnabled());
  await page.locator('#send').click();
  await page.locator('#status').filter({hasText: 'Sent 2 files.'}).waitFor();
  await article(page, 'second.bin').waitFor(); await article(page, 'third.bin').waitFor();
  assert.ok(await box.isHidden()); assert.deepEqual(await queued(page), []);
  assert.deepEqual(errors, []);
});

test('a lowered server limit rejects larger files locally, still uploads one at the limit, and the server refuses a bypass', async t => {
  const {page, errors} = await startFixture(t);
  await page.locator('#settings-button').click();
  const form = page.locator('#file-limit-settings');
  await form.locator('#file-limit-current').filter({hasText: 'Current maximum: 512 MB per file.'}).waitFor();
  await form.getByLabel('Size', {exact: true}).fill('2');
  await form.getByLabel('Unit', {exact: true}).selectOption('KB');
  await form.getByRole('button', {name: 'Save maximum file size'}).click();
  await form.locator('#file-limit-status').filter({hasText: 'Saved. Every device on this server now accepts files up to 2 KB.'}).waitFor();
  await page.locator('#timeline-button').click();
  await page.locator('#file').setInputFiles([file('over.bin', 2049)]);
  assert.match(await page.locator('#status').innerText(), /“over\.bin” is too large\. The limit on this server is 2 KB per file\./);
  assert.deepEqual(await queued(page), []);
  await page.locator('#file').setInputFiles([file('fits.bin', 2048)]);
  assert.deepEqual(await queued(page), ['fits.bin']);
  await page.locator('#send').click();
  await article(page, 'fits.bin').waitFor();
  // Without the app's own check, the server still enforces the current value.
  const bypass = await page.evaluate(async () => {
    const form = new FormData();
    form.append('file', new File([new Uint8Array(2049)], 'bypass.bin'));
    const response = await fetch('/api/v1/messages/file', {method: 'POST', body: form,
      headers: {Authorization: `Bearer ${localStorage.getItem('ferry_device_token')}`}});
    return {status: response.status, body: await response.json()};
  });
  assert.equal(bypass.status, 413);
  assert.equal(bypass.body.error.code, 'payload_too_large');
  assert.match(bypass.body.error.message, /maximum file size of 2 KB \(2048 bytes\)/);
  assert.equal(await article(page, 'bypass.bin').count(), 0);
  assert.deepEqual(errors, []);
});
