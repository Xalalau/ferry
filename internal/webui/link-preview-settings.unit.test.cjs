// Exercise stale responses, failed writes and cross-device updates without network or DOM timing.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {join} = require('node:path');
const vm = require('node:vm');
const create = vm.runInNewContext(readFileSync(join(__dirname, 'assets/link-preview-settings.js'), 'utf8') +
  '\ncreateLinkPreviewSettings', {AbortController, AbortSignal, Date, document: {querySelector: () => null}});
const deferred = () => { let resolve, reject; const promise = new Promise((yes, no) => { resolve = yes; reject = no; }); return {promise, resolve, reject}; };
const turn = () => new Promise(resolve => setImmediate(resolve));
function fixture() {
  let generation = 1, visible = true, identity = new AbortController();
  const listeners = {}, toggle = {checked: false, disabled: true, addEventListener: (kind, fn) => { listeners[kind] = fn; }};
  const status = {textContent: ''}, requests = [], applied = [];
  const settings = create({toggle, status, active: () => visible, session: () => generation, writeSignal: () => identity.signal,
    request(path, options) { const pending = deferred(); requests.push({path, options, ...pending}); return pending.promise; },
    lostSession() { generation++; identity.abort(); }, applied: value => applied.push(value)});
  return {toggle, status, requests, applied, settings,
    change(value) { toggle.checked = value; return listeners.change(); },
    leave() { visible = false; settings.clear(); },
    enter() { visible = true; return settings.load(); },
    disconnect() { generation++; identity.abort(); identity = new AbortController(); settings.disconnect(); },
  };
}
const answer = (request, enabled, status = 200) => request.resolve(Response.json({enabled}, {status}));

test('the server setting starts disabled and only an explicit enabled PUT turns it on', async () => {
  const f = fixture(), read = f.settings.load();
  assert.equal(f.toggle.disabled, true); assert.equal(f.requests[0].path, '/api/v1/settings/link-previews');
  answer(f.requests[0], false); await read;
  assert.equal(f.toggle.checked, false); assert.equal(f.toggle.disabled, false);
  const save = f.change(true), write = f.requests[1];
  assert.equal(write.options.method, 'PUT'); assert.deepEqual(JSON.parse(write.options.body), {enabled: true});
  assert.equal(f.toggle.checked, false, 'unconfirmed values do not take effect');
  answer(write, true); await save;
  assert.equal(f.toggle.checked, true); assert.deepEqual(f.applied, [false, true]);
});

test('leaving cancels reads, preserves submitted writes and reentry reads after the write settles', async () => {
  const f = fixture(), read = f.settings.load(); answer(f.requests[0], false); await read;
  const save = f.change(true), write = f.requests[1]; f.leave();
  assert.equal(write.options.signal.aborted, false);
  const reentry = f.enter(); await turn(); assert.equal(f.requests.length, 2);
  answer(write, true); await save; await turn();
  assert.equal(f.requests.length, 3); answer(f.requests[2], true); await reentry;
  assert.equal(f.toggle.checked, true);
});

test('a lost write answer is visible and never automatically repeated', async () => {
  const f = fixture(), read = f.settings.load(); answer(f.requests[0], false); await read;
  const save = f.change(true); f.requests[1].reject(new Error('connection lost')); await save;
  assert.equal(f.toggle.checked, false); assert.match(f.status.textContent, /Could not confirm/);
  const retry = f.settings.load(); assert.equal(f.requests[2].options.method, undefined);
  answer(f.requests[2], true); await retry;
  assert.equal(f.requests.filter(r => r.options.method === 'PUT').length, 1);
});

test('background reads apply another device setting, but a late read cannot undo a local write', async () => {
  const f = fixture(), read = f.settings.load(); answer(f.requests[0], false); await read;
  const poll = f.settings.poll(true), stale = f.requests[1];
  const save = f.change(true), write = f.requests[2]; assert.equal(stale.options.signal.aborted, true);
  answer(write, true); await save; answer(stale, false); await poll;
  assert.equal(f.toggle.checked, true);
  const later = f.settings.poll(true); answer(f.requests[3], false); await later;
  assert.equal(f.toggle.checked, false); assert.equal(f.applied.at(-1), false);
});

test('disconnect and malformed confirmations never enable previews in another session', async () => {
  const f = fixture(), abandoned = f.settings.load(); f.disconnect();
  answer(f.requests[0], true); await abandoned; assert.deepEqual(f.applied, []);
  const read = f.settings.load(); f.requests[1].resolve(Response.json({enabled: 'yes'})); await read;
  assert.equal(f.toggle.checked, false); assert.equal(f.toggle.disabled, true);
  assert.match(f.status.textContent, /Could not confirm/);
});


test('an unsupported settings API stops background polling but an explicit visit can discover an upgrade', async () => {
  const f = fixture(), read = f.settings.load(); answer(f.requests[0], false, 404); await read;
  assert.equal(f.toggle.disabled, true); assert.equal(f.toggle.checked, false);
  assert.match(f.status.textContent, /does not offer link previews/);
  await f.settings.poll(); await f.settings.poll(true);
  assert.equal(f.requests.length, 1, 'timers and visibility changes do not repeat an unsupported GET');
  const visit = f.settings.load(); assert.equal(f.requests.length, 2);
  answer(f.requests[1], true); await visit;
  const poll = f.settings.poll(true); answer(f.requests[2], false); await poll;
  assert.equal(f.toggle.checked, false, 'successful support discovery restores cross-device updates');
});

test('a new session checks support again and temporary server errors do not disable polling', async () => {
  const f = fixture(), read = f.settings.load(); answer(f.requests[0], false, 404); await read;
  f.disconnect();
  const nextSession = f.settings.poll(true); assert.equal(f.requests.length, 2);
  answer(f.requests[1], false, 503); await nextSession;
  assert.match(f.status.textContent, /HTTP 503/);
  const retry = f.settings.poll(true); assert.equal(f.requests.length, 3);
  answer(f.requests[2], true); await retry;
  assert.equal(f.toggle.checked, true);
});
