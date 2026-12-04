// Link previews are a server-wide opt-in: any device may have sent the links.
// Local display preferences can suppress cards but cannot enable server fetches.
function createLinkPreviewSettings({toggle, status, request, active, session, lostSession, applied, writeSignal}) {
  let confirmed = null, visit = null, pendingWrite = null, watching = null, nextPoll = 0;
  let message = '', unsupported = false;
  function render() {
    toggle.disabled = confirmed === null || pendingWrite !== null;
    toggle.checked = confirmed === true;
    status.textContent = message;
  }
  function accept(enabled) {
    confirmed = enabled;
    applied(enabled);
  }
  async function exchange(options, notice = '', expected) {
    const owner = session(), live = () => session() === owner && !options.signal.aborted;
    try {
      const response = await request('/api/v1/settings/link-previews', {cache: 'no-store', ...options});
      if (!live()) return;
      if (response.status === 401) return lostSession();
      if (response.status === 404) {
        unsupported = true;
        applied(false); confirmed = null; message = 'This server does not offer link previews.';
        return;
      }
      const payload = response.ok ? await response.json() : null;
      if (!live()) return;
      if (typeof payload?.enabled !== 'boolean' || expected !== undefined && payload.enabled !== expected) {
        message = `Could not confirm link previews. Server returned HTTP ${response.status}.`;
        return;
      }
      unsupported = false; accept(payload.enabled); message = notice;
    } catch {
      // A failed PUT may have reached the server. Never replay it automatically.
      if (live()) message = 'Could not confirm link previews. Check the connection, then open Settings again.';
    } finally { if (live()) render(); }
  }
  function clear() {
    visit?.abort(); visit = null;
    message = ''; render();
  }
  async function load() {
    clear();
    if (!active()) return;
    const view = visit = new AbortController();
    watching?.abort(); watching = null;
    if (pendingWrite) await pendingWrite;
    if (view !== visit || view.signal.aborted || !active()) return;
    confirmed = null; message = 'Checking link previews…'; render();
    try { await exchange({signal: AbortSignal.any([view.signal, writeSignal()])}); }
    finally { if (visit === view) visit = null; }
  }
  async function poll(force = false) {
    // Older servers advertise link previews without the shared settings API.
    // A settings visit can check for an upgrade; timers must not repeat a 404.
    if (unsupported || pendingWrite || watching || visit || !force && Date.now() < nextPoll) return;
    nextPoll = Date.now() + 15000;
    const view = watching = new AbortController();
    try { await exchange({signal: AbortSignal.any([view.signal, writeSignal()])}); }
    finally { if (watching === view) watching = null; }
  }
  toggle.addEventListener('change', async () => {
    if (!active() || pendingWrite || confirmed === null || document.querySelector('dialog[open]')) return render();
    const enabled = toggle.checked;
    watching?.abort(); watching = null;
    visit?.abort(); visit = null;
    const owner = session();
    const write = exchange({method: 'PUT', headers: {'Content-Type': 'application/json'},
      body: JSON.stringify({enabled}), signal: writeSignal()},
      enabled ? 'On for every device on this server.' : 'Off for every device on this server.', enabled);
    pendingWrite = write; message = 'Saving…'; render();
    await write;
    if (pendingWrite === write) pendingWrite = null;
    if (owner === session()) render();
  });
  return {load, clear, poll, disconnect() {
    visit?.abort(); watching?.abort(); visit = watching = pendingWrite = null;
    confirmed = null; message = ''; unsupported = false; nextPoll = 0; render();
  }};
}
