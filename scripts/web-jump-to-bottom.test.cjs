// The jump-to-bottom arrow on a short history, against the packaged server (FERRY_BIN).
// node --test --test-concurrency=1 scripts/web-jump-to-bottom.test.cjs
// Keep the unpaged opening, focus and return-to-chat checks here. Paged history,
// peer updates while reading and own-send/upload races are covered by web-paging.test.cjs.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {startFixture, sendText} = require('./web-test-fixture.cjs');

// One request per message, through the same API the composer uses.
async function seed(page, count) {
  await page.evaluate(async count => {
    const headers = {Authorization: `Bearer ${localStorage.getItem('ferry_device_token')}`, 'Content-Type': 'application/json'};
    for (let i = 1; i <= count; i++) {
      const response = await fetch('/api/v1/messages/text', {method: 'POST', headers, body: JSON.stringify({text: `Note ${i}`})});
      if (!response.ok) throw new Error(`Seed message ${i}: ${response.status}`);
    }
  }, count);
}

// A tap during an inertial fling stops scrolling instead of activating a control.
function waitForScrollToSettle(page) {
  return page.evaluate(() => new Promise(resolve => {
    let last = scrollY, stable = 0;
    function check() {
      stable = last === scrollY ? stable + 1 : 0; last = scrollY;
      if (stable >= 6) resolve(); else requestAnimationFrame(check);
    }
    requestAnimationFrame(check);
  }));
}

for (const touch of [false, true]) test(`Jump to bottom on a short history: ${touch ? 'narrow touch' : 'desktop'} reader`, async t => {
  const contextOptions = touch ? {viewport: {width: 390, height: 780}, isMobile: true, hasTouch: true} : {};
  const {peer, errors, fixtureContext} = await startFixture(t, null, null, {contextOptions});
  await seed(peer, 40);
  // The reader joins after the history exists, counting painted frames that show the arrow while the chat opens.
  const context = await fixtureContext();
  await context.addInitScript(() => {
    window.arrowFrames = 0;
    requestAnimationFrame(function count() {
      const arrow = document.querySelector('#jump-to-bottom');
      if (arrow && arrow.checkVisibility()) window.arrowFrames++;
      requestAnimationFrame(count);
    });
  });
  const page = await context.newPage();
  await page.goto(new URL(peer.url()).origin);
  await page.locator('#composer').waitFor();
  const control = page.locator('#jump-to-bottom'), jump = page.getByRole('button', {name: 'Jump to bottom', exact: true});
  const rows = page.locator('#messages article.message'), field = page.locator('#text');
  const press = target => touch ? target.tap() : target.click();
  const draft = 'Trip checklist\nTickets\nPassport\nCharger\nAdapter\nWater\nLunch\nRaincoat';
  const cdp = await page.context().newCDPSession(page);
  async function readUp() {
    // The reader's own gesture, 100px up from the end: within the old 140px auto-follow band, but outside the 48px end zone.
    // It starts once the chat is at rest: a short synthetic drag during the smooth follow of a new message is mostly swallowed.
    await waitForScrollToSettle(page);
    if (touch) {
      await cdp.send('Input.dispatchTouchEvent', {type: 'touchStart', touchPoints: [{x: 210, y: 200}]});
      try {
        for (const y of [220, 240, 260, 280, 300]) await cdp.send('Input.dispatchTouchEvent', {type: 'touchMove', touchPoints: [{x: 210, y}]});
        await jump.waitFor({timeout: 5000});
      } finally { await cdp.send('Input.dispatchTouchEvent', {type: 'touchEnd', touchPoints: []}); }
      await waitForScrollToSettle(page);
    } else {
      await page.mouse.move(850, 200); await page.mouse.wheel(0, -100);
    }
    await jump.waitFor({timeout: 5000});
  }
  async function atEnd() {
    await page.waitForFunction(() => {
      const el = document.scrollingElement;
      return Math.abs(el.scrollHeight - el.clientHeight - el.scrollTop) <= 1;
    });
    await control.waitFor({state: 'hidden'});
  }
  await page.bringToFront();
  await rows.nth(39).waitFor({state: 'attached'});
  await atEnd();
  assert.equal(await page.evaluate(() => window.arrowFrames), 0, 'Opening the chat must not flash the arrow');
  await field.fill(draft); // A taller composer must not cover the newest message.
  await atEnd();
  await readUp();
  const arrow = await jump.boundingBox(), form = await page.locator('#composer').boundingBox();
  assert.ok(arrow.y + arrow.height <= form.y, 'The arrow must sit above the composer');
  await press(jump);
  await atEnd();
  const last = await rows.last().boundingBox(), shell = await page.locator('#composer-shell').boundingBox();
  assert.ok(last.y >= 0 && last.y + last.height <= shell.y, 'The expanded composer covers the newest message');
  assert.equal(await page.evaluate(() => document.activeElement?.id), 'composer', 'Focus must move to the composer, not the page');
  if (!touch) { await readUp(); await jump.press('Enter'); await atEnd(); }
  assert.equal(await field.inputValue(), draft);

  // Back at the end, new messages are followed again.
  await sendText(peer, 'Peer confirmed the platform');
  await page.bringToFront();
  await rows.last().filter({hasText: 'Peer confirmed the platform'}).waitFor({state: 'attached'});
  await atEnd();

  await readUp(); // Leave chat while its control is showing.
  await page.locator('#device-button').click();
  await page.locator('#devices-page').waitFor();
  assert.ok(await control.isHidden(), 'Jump to bottom leaked into Devices');
  await page.locator('#timeline-button').click();
  await page.locator('#conversation').waitFor();
  const away = await page.evaluate(() => document.documentElement.scrollHeight - innerHeight - scrollY > 48);
  assert.equal(await control.isVisible(), away, 'Returning to the timeline must refresh the arrow');
  assert.deepEqual(errors, []);
});
