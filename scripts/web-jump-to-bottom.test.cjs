// The jump-to-bottom arrow on a short history, against the packaged server (FERRY_BIN).
// node --test --test-concurrency=1 scripts/web-jump-to-bottom.test.cjs
// Brought over from upstream's test of the same name and adapted to this fork: the shared
// fixture, the fork's live poll, and the fork's follow rule (decided 2026-11-30: a new message
// is followed only from the newest one, this device's own send included). The 10,000-message
// history, the empty chat and the Send-in-flight cases stay in web-paging.test.cjs.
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
  const rows = page.locator('#messages article.message'), field = page.locator('#text'), send = page.locator('#send');
  const press = target => touch ? target.tap() : target.click();
  const draft = 'Trip checklist\nTickets\nPassport\nCharger\nAdapter\nWater\nLunch\nRaincoat';
  const update = 'Peer added the train times', latest = rows.last().filter({hasText: update});
  const cdp = await page.context().newCDPSession(page);
  const gap = () => page.evaluate(() => { const el = document.scrollingElement; return el.scrollHeight - el.clientHeight - el.scrollTop; });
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
  // The same older row, measured before and after: the reader's place, not a scroll offset.
  async function place() {
    const anchor = await rows.evaluateAll(els => {
      const row = els.find(el => el.getBoundingClientRect().top >= 100);
      return {id: row.dataset.messageId, y: row.getBoundingClientRect().top};
    });
    return async why => {
      // Allow a mistaken smooth follow to finish before measuring.
      await page.waitForResponse(r => new URL(r.url()).searchParams.has('after_edit'));
      await waitForScrollToSettle(page);
      const y = (await page.locator(`#messages article[data-message-id="${anchor.id}"]`).boundingBox()).y;
      assert.ok(Math.abs(y - anchor.y) <= 2, `${why}: the reader moved by ${y - anchor.y}px`);
      assert.ok(await jump.isVisible(), `${why}: the arrow must stay while the reader is away from the end`);
      assert.ok(await gap() > 48, `${why}: the reader is at the end`);
    };
  }

  await page.bringToFront();
  await rows.nth(39).waitFor({state: 'attached'});
  await atEnd();
  assert.equal(await page.evaluate(() => window.arrowFrames), 0, 'Opening the chat must not flash the arrow');
  await field.fill(draft); // A taller composer must not cover the newest message.
  await atEnd();
  // Everything but the live poll: jumping must neither send nor read.
  const requests = [];
  page.on('request', r => {
    const u = new URL(r.url());
    if (!/\/messages(?:\/|$)/.test(u.pathname)) return;
    const poll = r.method() === 'GET' && u.searchParams.has('after_edit') && !u.searchParams.has('before') && !u.searchParams.has('history');
    if (!poll) requests.push(`${r.method()} ${u.pathname}`);
  });
  await readUp();
  assert.ok(await jump.evaluate(el => {
    const {x, y, width, height} = el.getBoundingClientRect();
    return width >= 44 && height >= 44 && el.contains(document.elementFromPoint(x + width / 2, y + height / 2));
  }), 'Jump must present a reachable 44px target');
  const arrow = await jump.boundingBox(), form = await page.locator('#composer').boundingBox();
  assert.ok(arrow.y + arrow.height <= form.y, 'The arrow must sit above the composer');
  let kept = await place();
  await sendText(peer, update);
  await page.bringToFront();
  await latest.waitFor({state: 'attached'});
  await kept('A peer update');

  await press(jump);
  await atEnd();
  const last = await latest.boundingBox(), shell = await page.locator('#composer-shell').boundingBox();
  assert.ok(last.y >= 0 && last.y + last.height <= shell.y, 'The expanded composer covers the newest message');
  assert.equal(await page.evaluate(() => document.activeElement?.id), 'composer', 'Focus must move to the composer, not the page');
  if (!touch) { await readUp(); await jump.press('Enter'); await atEnd(); }
  assert.equal(await field.inputValue(), draft);

  // Back at the end, new messages are followed again.
  await sendText(peer, 'Peer confirmed the platform');
  await page.bringToFront();
  await rows.last().filter({hasText: 'Peer confirmed the platform'}).waitFor({state: 'attached'});
  await atEnd();
  assert.deepEqual(requests, [], 'Jumping must not send or read anything; ordinary live polls are allowed');

  // This device's own send follows the same rule: away from the newest message it does not pull
  // the reader down (upstream scrolls it into view); from the newest message it is followed.
  const own = 'Sent while reading older messages';
  await field.fill(own);
  await atEnd();
  await readUp();
  kept = await place();
  await press(send);
  await rows.filter({hasText: own}).waitFor({state: 'attached'});
  await kept('This device’s own send');
  await press(jump);
  await atEnd();
  const mine = await rows.last().filter({hasText: own}).boundingBox();
  assert.ok(mine.y >= 0 && mine.y + mine.height <= (await page.locator('#composer-shell').boundingBox()).y, 'The arrow must reach this device’s own message');
  await field.fill('Sent from the newest message');
  await press(send);
  await rows.last().filter({hasText: 'Sent from the newest message'}).waitFor({state: 'attached'});
  await atEnd();
  assert.deepEqual(requests, ['POST /api/v1/messages/text', 'POST /api/v1/messages/text'], 'Only this device’s two sends');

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
