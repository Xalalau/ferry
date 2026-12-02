// Packaged-server regression. Uses only the fixture's disposable database and browser profiles.
const {test} = require('node:test');
const {openChatView, openView} = require('../internal/webui/test-actions.cjs');
const assert = require('node:assert/strict');
const {execFileSync} = require('node:child_process');
const path = require('node:path');
const {startFixture, sendText, readZIPMembers} = require('./web-test-fixture.cjs');

function seedStore(dir) {
  // One transaction makes the 10k-history case fast and deterministic, including old stars.
  execFileSync('python3', ['-c', `import sqlite3,sys
with sqlite3.connect(sys.argv[1]) as db:
 db.executemany("INSERT INTO messages(id,kind,sender_name,text_body,created_at,timeline_id) VALUES (?,'text','Peer',?,'2026-11-01T12:00:00Z','default')", ((f'{i:032x}', f'note {i:05}') for i in range(1,10001)))
 db.execute('INSERT INTO message_favorites(message_id,favorite) SELECT id,1 FROM messages WHERE sequence<=101 ORDER BY sequence')`, path.join(dir, 'ferry.db')]);
}
const rowSeqs = list => list.evaluateAll(els => els.map(el => Number(el.dataset.sequence)));
const seqs = (start, n, step=1) => Array.from({length:n}, (_,i) => start+i*step);

// Approach an edge with a real wheel gesture. Hold that HTTP request while the
// reader keeps moving; measure the same visible message before and after paint.
async function approach(page, selector, older, match) {
  const area = page.locator(selector);
  const h = await page.evaluate(()=>innerHeight);
  await area.evaluate((el, older) => {
    const edge = older ? el.getBoundingClientRect().top : el.getBoundingClientRect().bottom;
    scrollBy(0, edge - (older ? -2 : 3) * innerHeight);
  }, older);
  await page.mouse.move(900,320);
  let unlock, handled, pending = false;
  const gate = new Promise(resolve=>{ unlock=resolve; }), sent = new Promise(resolve=>{ handled=resolve; });
  const intercept = async route=>{ pending=true; await gate; try { await route.continue(); } finally { handled(); } };
  await page.route(match, intercept);
  try {
    const asked = page.waitForRequest(r=>match(new URL(r.url())),{timeout:7000});
    await page.mouse.wheel(0, (older?-1:1)*Math.round(h*1.4));
    await asked;
    await page.mouse.wheel(0,(older?-1:1)*35);
    await page.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))));
    const distance = await area.evaluate((el,older)=>older ? -el.getBoundingClientRect().top : el.getBoundingClientRect().bottom-innerHeight,older);
    assert.ok(distance>60, `Demand request must start while the edge is offscreen (${distance}px)`);
    const anchor = await area.evaluate(el=>{
      const item = [...el.querySelectorAll('article')].find(row=>{const b=row.getBoundingClientRect();return b.top>70 && b.top<innerHeight-100;});
      return {id:item.dataset.messageId,y:item.getBoundingClientRect().top};
    });
    return async () => {
      const y = await area.locator(`article[data-message-id="${anchor.id}"]`).evaluate(el=>el.getBoundingClientRect().top);
      assert.ok(Math.abs(y-anchor.y)<=2,`Offscreen load moved the visible message by ${y-anchor.y}px`);
    };
  } finally { unlock(); if (pending) await sent; await page.unroute(match,intercept); }
}

// Count the real HTTP requests and the actual published DOM, not a mock repository's calls.
test('10,000 messages: open only the latest 50, read older on demand and keep live updates', async t => {
  const {page: first, peer, errors} = await startFixture(t, null, null, {seedStore});
  const page = await first.context().newPage();
  const reads = [];
  page.on('request', r => { const u = new URL(r.url()); if (r.method()==='GET' && u.pathname.endsWith('/messages')) reads.push(u.searchParams); });
  const nextPoll = () => page.waitForResponse(r => {
    const u = new URL(r.url()); return u.pathname.endsWith('/messages') && u.searchParams.has('after_edit') && !u.searchParams.has('history');
  });
  await page.bringToFront(); await page.goto(first.url());
  const chat = page.locator('#messages article.message');
  await chat.nth(49).waitFor({state:'attached'});
  for (let i=0;i<2;i++) await nextPoll();
  assert.deepEqual(await rowSeqs(chat), seqs(9951,50));
  assert.deepEqual(reads.filter(q=>q.has('history')).map(q=>[q.get('history'),q.get('limit'),Number(q.get('before'))]), [['timeline','50',0]]);
  assert.ok(reads.filter(q=>q.has('after')).every(q=>Number(q.get('after')) >= 10000), 'Idle polls must not replay old messages');
  assert.ok(await page.evaluate(() => innerHeight+scrollY >= document.body.offsetHeight-140), 'Chat should open at the newest message');
  const older = page.locator('#conversation').getByRole('button',{name:/older|earlier|previous 50/i});
  await older.focus();
  const original = chat.first(), firstID = await original.getAttribute('data-message-id');
  const anchored = page.locator(`#messages article[data-message-id="${firstID}"]`);
  const beforeY = (await anchored.boundingBox()).y;
  await older.press('Enter');
  await chat.nth(99).waitFor({state:'attached'});
  assert.deepEqual(await rowSeqs(chat),seqs(9901,100));
  assert.ok(Math.abs((await anchored.boundingBox()).y - beforeY) <= 2, 'Prepending must preserve the original reading position');
  const historyPage = (kind,before) => u=>u.pathname.endsWith('/messages') && u.searchParams.get('history')===kind && Number(u.searchParams.get('before'))===before;
  const steadyChat = await approach(page,'#messages',true,historyPage('timeline',9901));
  await chat.nth(149).waitFor({state:'attached'}); await steadyChat();
  assert.deepEqual(await rowSeqs(chat),seqs(9851,150));
  assert.deepEqual(reads.filter(q=>q.get('history')==='timeline').map(q=>Number(q.get('before'))),[0,9951,9901]);
  await sendText(peer, 'live after paging'); await page.bringToFront();
  await chat.filter({hasText:'live after paging'}).waitFor({state:'attached'});
  assert.deepEqual(await rowSeqs(chat),seqs(9851,151));

  await page.locator('#text').fill('keep my draft');
  await openChatView(page, 'favorites');
  const favorites = page.locator('#favorites-results article');
  await favorites.nth(49).waitFor({state:'attached'});
  assert.deepEqual(await rowSeqs(favorites),seqs(101,50,-1));
  const steadyStars = await approach(page,'#favorites-results',false,historyPage('favorites',52));
  await favorites.nth(99).waitFor({state:'attached'}); await steadyStars();
  assert.deepEqual(await rowSeqs(favorites),seqs(101,100,-1));
  assert.deepEqual(reads.filter(q=>q.get('history')==='favorites').map(q=>[q.get('limit'),Number(q.get('before'))]),[['50',0],['50',52]]);
  assert.equal(await chat.count(),151, 'Fetching old favorites must not populate the chat');
  await favorites.last().getByRole('button',{name:'Go to message'}).click();
  await page.locator('#messages article[data-sequence="2"]:focus').waitFor();
  assert.equal(await page.locator('#text').inputValue(), 'keep my draft');
  await openChatView(page, 'search'); await page.locator('#search-query').fill('note');
  await page.locator('#search-submit').click();
  const matches = page.locator('#search-results article');
  await matches.nth(49).waitFor({state:'attached'});
  assert.deepEqual(await rowSeqs(matches),seqs(10000,50,-1));
  const steadyHits = await approach(page,'#search-results',false,u=>u.pathname.endsWith('/search') && u.searchParams.get('before')==='9951');
  await matches.nth(99).waitFor({state:'attached'}); await steadyHits();
  assert.deepEqual(await rowSeqs(matches),seqs(10000,100,-1));
  assert.deepEqual(errors, []);
});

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

test('a mobile web reader can page chat and results by touch without reaching the list edge', async t => {
  const {page,errors} = await startFixture(t,null,null,{seedStore,contextOptions:{viewport:{width:390,height:780},hasTouch:true,isMobile:true}});
  await page.bringToFront();
  const cdp = await page.context().newCDPSession(page);
  async function drag(selector, older) {
    const list = page.locator(selector), rows = list.locator('article');
    await rows.nth(49).waitFor({state:'attached'});
    await list.evaluate((el,older)=>{
      const edge = el.getBoundingClientRect()[older?'top':'bottom'];
      scrollBy(0,edge-(older?-1.6:2.6)*innerHeight);
    },older);
    const y0 = older?160:630, delta = older?80:-80;
    await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:210,y:y0}]});
    try {
      for(let i=1;i<=6;i++) await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:210,y:y0+i*delta}]});
      await rows.nth(99).waitFor({state:'attached',timeout:8000});
    } finally { await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]}); }
    await waitForScrollToSettle(page);
    assert.equal(await rows.count(),100);
  }
  await drag('#messages',true);
  // Switch fixtures by keyboard: a tap can be consumed by Chromium to end the
  // preceding synthetic fling. The page requests themselves must all be driven by touch.
  await openChatView(page, 'favorites', 'press'); await page.locator('#favorites-page').waitFor(); await drag('#favorites-results',false);
  await openChatView(page, 'search', 'press'); await page.locator('#search-query').fill('note');
  await page.locator('#search-submit').press('Enter'); await drag('#search-results',false);
  assert.deepEqual(errors,[]);
});

// The reader's own scroll gesture, 100px up from the end: within the old 140px
// auto-follow band, but outside the 48px end zone.
async function readUpFromEnd(page, cdp, touch, jump) {
  if (touch) {
    await cdp.send('Input.dispatchTouchEvent', {type:'touchStart', touchPoints:[{x:210, y:200}]});
    try {
      for (const y of [220,240,260,280,300]) await cdp.send('Input.dispatchTouchEvent', {type:'touchMove', touchPoints:[{x:210, y}]});
      await jump.waitFor({timeout:5000});
    } finally { await cdp.send('Input.dispatchTouchEvent', {type:'touchEnd', touchPoints:[]}); }
    await waitForScrollToSettle(page);
  } else {
    await page.mouse.move(850,200); await page.mouse.wheel(0,-100);
  }
  await jump.waitFor({timeout:5000});
}

test('Jump to bottom stays hidden in an empty chat', async t => {
  const {page} = await startFixture(t);
  await page.locator('#welcome-guide').waitFor();
  assert.ok(await page.locator('#jump-to-bottom').isHidden());
});

for (const touch of [false, true]) test(`Jump to bottom: ${touch ? 'narrow touch' : 'desktop'} reader`, async t => {
  const contextOptions = touch ? {viewport:{width:390,height:780}, isMobile:true, hasTouch:true} : {};
  const {page, peer, errors} = await startFixture(t, null, null, {seedStore, contextOptions});
  const control = page.locator('#jump-to-bottom'), jump = page.getByRole('button', {name:'Jump to bottom', exact:true});
  const rows = page.locator('#messages article.message'), field = page.locator('#text');
  const draft = 'Trip checklist\nTickets\nPassport\nCharger\nAdapter\nWater\nLunch\nRaincoat';
  const update = 'Peer added the train times', latest = rows.last().filter({hasText:update});
  const cdp = await page.context().newCDPSession(page);
  const readUp = () => readUpFromEnd(page, cdp, touch, jump);
  async function atEnd() {
    await page.waitForFunction(() => {
      const el = document.scrollingElement;
      return Math.abs(el.scrollHeight - el.clientHeight - el.scrollTop) <= 1;
    });
    await control.waitFor({state:'hidden'});
  }

  await page.bringToFront();
  await page.locator('#history-more').waitFor(); // Older pages exist, but the jump must not request one.
  await atEnd();
  await field.fill(draft);
  await atEnd();
  const requests = [];
  page.on('request', r => {
    const u = new URL(r.url());
    if (!/\/messages(?:\/|$)/.test(u.pathname)) return;
    const poll = r.method() === 'GET' && u.searchParams.has('after_edit') && !u.searchParams.has('before') && !u.searchParams.has('history');
    if (!poll) requests.push(`${r.method()} ${u.pathname}${u.search}`);
  });
  await readUp();
  assert.equal(await jump.getAttribute('id'), 'jump-to-bottom');
  assert.ok(await jump.evaluate(el => {
    const {x, y, width, height} = el.getBoundingClientRect();
    return width >= 44 && height >= 44 && el.contains(document.elementFromPoint(x + width/2, y + height/2));
  }), 'Jump must present a reachable 44px target');
  const anchor = await rows.evaluateAll(els => {
    const row = els.find(el => el.getBoundingClientRect().top >= 100);
    return {id:row.dataset.messageId, y:row.getBoundingClientRect().top};
  });
  await sendText(peer, update);
  await page.bringToFront();
  await latest.waitFor({state:'attached'});
  // Allow a mistaken smooth auto-follow to finish before measuring the same row.
  await page.waitForResponse(r => new URL(r.url()).searchParams.has('after_edit'));
  const anchored = page.locator(`#messages article[data-message-id="${anchor.id}"]`);
  assert.ok(Math.abs((await anchored.boundingBox()).y - anchor.y) <= 2, 'A peer update moved the reader');
  if (process.env.FERRY_SCREENSHOTS) await page.screenshot({path:path.join(process.env.FERRY_SCREENSHOTS, `jump-to-bottom-${touch ? 'phone' : 'desktop'}.png`)});

  if (touch) await jump.tap(); else await jump.click();
  await atEnd();
  const last = await latest.boundingBox(), composer = await page.locator('#composer-shell').boundingBox();
  assert.ok(last.y >= 0 && last.y + last.height <= composer.y, 'The expanded composer covers the newest message');
  if (!touch) { await readUp(); await jump.press('Enter'); await atEnd(); }
  assert.equal(await field.inputValue(), draft);
  await readUp(); // Leave chat while its control is showing.
  assert.deepEqual(requests, [], 'Jumping must not send or page; ordinary live polls are allowed');
  for (const view of ['favorites', 'search', 'export', 'devices', 'settings']) {
    await openView(page, view);
    await page.locator(`#${view}-page`).waitFor();
    assert.ok(await control.isHidden(), `Jump to bottom leaked into ${view}`);
  }
  assert.deepEqual(errors, []);
});

// Decided (Victor, 2026-11-30): a new message is followed only from the newest one, this device's own send included.
for (const touch of [false, true]) test(`Own send follows only from the newest message: ${touch ? 'narrow touch' : 'desktop'} reader`, async t => {
  const contextOptions = touch ? {viewport:{width:390,height:780}, isMobile:true, hasTouch:true} : {};
  const {page, errors} = await startFixture(t, null, null, {seedStore, contextOptions});
  const jump = page.locator('#jump-to-bottom'), rows = page.locator('#messages article.message'), field = page.locator('#text');
  const send = page.locator('#send'), press = control => touch ? control.tap() : control.click();
  const cdp = await page.context().newCDPSession(page);
  const gap = () => page.evaluate(() => { const el = document.scrollingElement; return el.scrollHeight - el.clientHeight - el.scrollTop; });
  const extent = () => page.evaluate(() => document.scrollingElement.scrollHeight);
  const tall = label => `${label}\nTickets\nPassport\nCharger\nAdapter\nWater\nLunch\nRaincoat`;
  const sent = label => rows.filter({hasText:label});
  async function atEnd() {
    await page.waitForFunction(() => {
      const el = document.scrollingElement;
      return Math.abs(el.scrollHeight - el.clientHeight - el.scrollTop) <= 1;
    });
    await jump.waitFor({state:'hidden'});
  }
  // The same older row, measured before and after: the reader's place, not a scroll offset.
  async function place() {
    const anchor = await rows.evaluateAll(els => {
      const row = els.find(el => el.getBoundingClientRect().top >= 100);
      return {id:row.dataset.messageId, y:row.getBoundingClientRect().top};
    });
    return async why => {
      // Allow a mistaken smooth follow to finish before measuring.
      await page.waitForResponse(r => new URL(r.url()).searchParams.has('after_edit'));
      await waitForScrollToSettle(page);
      const y = (await page.locator(`#messages article[data-message-id="${anchor.id}"]`).boundingBox()).y;
      assert.ok(Math.abs(y - anchor.y) <= 2, `${why}: the reader moved by ${y - anchor.y}px`);
      assert.ok(await jump.isVisible(), `${why}: the arrow is the way back`);
      assert.ok(await gap() > 48, `${why}: the reader is at the end`);
    };
  }
  // Hold matching requests until released; settle every held route before removing the handler.
  async function gate(match) {
    let open;
    const opened = new Promise(resolve => { open = resolve; }), routes = new Set();
    const hold = route => { const done = opened.then(() => route.continue()).catch(() => {}); routes.add(done); return done; };
    await page.route(match, hold);
    return async () => { open(); await Promise.all(routes); await page.unroute(match, hold); };
  }
  // A pre-send response and a failed refresh must not release the reader's place.
  async function stalePoll() {
    let ready, open, failed, held, first = true;
    const arrived = new Promise(resolve => { ready = resolve; });
    const opened = new Promise(resolve => { open = resolve; });
    const failure = new Promise(resolve => { failed = resolve; });
    const match = url => url.pathname.endsWith('/messages') && url.searchParams.has('after_edit');
    const handler = route => {
      if (!first) return route.fulfill({status:503, json:{error:{message:'Timeline refresh interrupted'}}}).then(failed);
      first = false;
      held = (async () => {
        const response = await route.fetch(); ready(); await opened;
        await route.fulfill({response});
      })();
      return held;
    };
    await page.route(match, handler); await arrived;
    return async () => {
      open(); await held; await failure;
      await page.getByText('Timeline refresh interrupted', {exact:true}).waitFor();
      await page.unroute(match, handler);
    };
  }
  async function unreadableReceipt(pattern) {
    await page.route(pattern, async route => {
      const response = await route.fetch();
      await route.fulfill({response, body:'{'});
    }, {times:1});
  }
  // Hold this device's POST so the reader can move while the Send is in flight.
  async function held(pattern, act) {
    const release = await gate(pattern);
    try {
      const asked = page.waitForRequest(pattern);
      await press(send); await asked;
      await act();
    } finally { await release(); }
  }

  await page.bringToFront();
  await page.locator('#history-more').waitFor();
  await atEnd();

  // A tall draft makes the page taller; sending it gives that height back. A reader who is away
  // from the end by less than that ends up inside the end zone without having moved.
  const rest = await extent();
  await field.fill(tall('Away with a tall draft'));
  await page.waitForFunction(old => document.scrollingElement.scrollHeight > old, rest);
  await atEnd();
  const shrink = await extent() - rest;
  assert.ok(shrink > 48, `The draft must outgrow the end zone (${shrink}px)`);
  await page.evaluate(up => window.scrollBy({top:-up, behavior:'instant'}), shrink + 24);
  await jump.waitFor();
  let kept = await place();
  // Keep the row back until the composer has given that height up: by then only the place
  // sampled at Send tells this reader from one who is at the end.
  const rowsArrive = await stalePoll();
  if (!touch) await unreadableReceipt('**/api/v1/messages/text');
  try {
    await press(send);
    await page.waitForFunction(old => document.querySelector('#text').value === '' && document.scrollingElement.scrollHeight <= old + 1, rest);
    assert.ok(await gap() <= 48, 'The cleared draft must leave this reader inside the end zone');
  } finally { await rowsArrive(); }
  await sent('Away with a tall draft').waitFor({state:'attached'});
  await kept('A confirmed send after an interrupted timeline read');

  await press(jump); await atEnd();
  await field.fill(tall('From the end with a tall draft'));
  await atEnd();
  await press(send);
  await sent('From the end with a tall draft').waitFor({state:'attached'});
  await atEnd();
  const last = await sent('From the end with a tall draft').boundingBox(), composer = await page.locator('#composer-shell').boundingBox();
  assert.ok(last.y >= 0 && last.y + last.height <= composer.y, 'A send from the end must show its message above the composer');

  // Inside the end zone, where no arrow shows, is the end too.
  await page.evaluate(() => window.scrollBy({top:-30, behavior:'instant'}));
  assert.ok(await jump.isHidden());
  await field.fill('From the end zone'); await press(send);
  await sent('From the end zone').waitFor({state:'attached'});
  await atEnd();

  // Several files are one Send: each row lands by where the reader was when they chose it.
  const txt = name => ({name, mimeType:'text/plain', buffer:Buffer.from(name)});
  await page.locator('#file').setInputFiles([txt('end-one.txt'), txt('end-two.txt'), txt('end-three.txt')]);
  await atEnd();
  await press(send);
  await page.locator('#messages').getByText('end-three.txt').first().waitFor({state:'attached'});
  await page.locator('#attachment-queue').waitFor({state:'hidden'});
  await atEnd();
  await readUpFromEnd(page, cdp, touch, jump);
  await page.locator('#file').setInputFiles([txt('away-one.txt'), txt('away-two.txt'), txt('away-three.txt')]);
  kept = await place();
  await unreadableReceipt('**/api/v1/messages/file');
  await press(send);
  await page.locator('#messages').getByText('away-three.txt').first().waitFor({state:'attached'});
  await page.locator('#attachment-queue').waitFor({state:'hidden'});
  await kept('A file queue sent from older messages');

  // The reader's own travel while the Send is in flight counts; the place sampled at Send does not outlive it.
  await press(jump); await atEnd();
  await field.fill('Left the end while sending');
  await held('**/api/v1/messages/text', async () => {
    await readUpFromEnd(page, cdp, touch, jump);
    kept = await place();
  });
  await sent('Left the end while sending').waitFor({state:'attached'});
  await kept('A reader who left the end during the send');

  await field.fill('Returned to the end while sending');
  await held('**/api/v1/messages/text', async () => { await press(jump); await atEnd(); });
  await sent('Returned to the end while sending').waitFor({state:'attached'});
  await atEnd();
  assert.deepEqual(errors, []);
});

test('individual downloads on a phone: 25/25/1, reversible pages and a complete ZIP', async t => {
  const {page,peer,errors} = await startFixture(t, null, null, {contextOptions:{viewport:{width:320,height:640},hasTouch:true}});
  // Use actual uploads so the downloaded ZIP proves the scope is independent of the displayed page.
  await peer.evaluate(async () => {
    const headers = {Authorization:`Bearer ${localStorage.getItem('ferry_device_token')}`};
    for(let i=1;i<=51;i++) {
      const form = new FormData(); form.append('file',new Blob([`payload ${i}`],{type:'text/plain'}),`sample-${i}.txt`);
      const r = await fetch('/api/v1/messages/file',{method:'POST',headers,body:form}); if(!r.ok) throw Error(`Fixture upload ${i}: ${r.status}`);
    }
  });
  await page.locator('#export-button').click(); await page.locator('#export-prepare').tap();
  const items = page.locator('#export-files li');
  const next = page.locator('#export-page').getByRole('button',{name:/next/i}), prev = page.locator('#export-page').getByRole('button',{name:/previous/i});
  async function verify(start,n) {
    await items.first().filter({hasText:`sample-${start}.txt`}).waitFor();
    assert.equal(await items.count(),n);
    assert.deepEqual((await items.allInnerTexts()).map(text=>text.match(/sample-\d+\.txt/)[0]),seqs(start,n).map(i=>`sample-${i}.txt`));
    assert.equal(await page.evaluate(()=>document.documentElement.scrollWidth <= innerWidth),true);
    assert.equal(await page.locator('#export-transcript-row button').count(),1);
  }
  await verify(1,25); assert.ok(await prev.isDisabled()); await next.tap();
  await verify(26,25);
  if (process.env.FERRY_SCREENSHOTS) {
    await page.locator('#export-pager').scrollIntoViewIfNeeded();
    await page.screenshot({path:path.join(process.env.FERRY_SCREENSHOTS,'download-pages-phone.png')});
  }
  await next.tap(); await verify(51,1); assert.ok(await next.isDisabled());
  await prev.press('Enter'); await verify(26,25);
  const download = page.waitForEvent('download'); await page.locator('#export-zip').tap();
  const entries = await readZIPMembers(await download);
  assert.equal(entries.length,52);
  const originals = entries.filter(([name])=>name.startsWith('files/'));
  assert.equal(originals.length,51);
  assert.deepEqual(new Set(originals.map(([, ,bytes])=>Buffer.from(bytes,'base64').toString())),new Set(seqs(1,51).map(i=>`payload ${i}`)));
  assert.deepEqual(errors,[]);
});
