from pathlib import Path
import hashlib, json, os, sys, urllib.request
base = 'http://127.0.0.1:8080'
def request(path, data=None, binary=False):
    headers = {'Content-Type':'application/json', 'X-Ferry-Device-Kind':'iphone'}
    if path != '/api/v1/access/join':
        headers['Authorization'] = 'Bearer ' + token
    req = urllib.request.Request(base + path, json.dumps(data).encode() if data else None, headers)
    with urllib.request.urlopen(req, timeout=10) as res:
        return res.read() if binary else json.load(res)
state = Path(os.environ['RUNNER_TEMP']) / 'ios-share-local.json'
if sys.argv[1] == 'seed':
    token = request('/api/v1/access/join',{'device_name':'iOS test','password':''})['token']
    room = request('/api/v1/timelines',{'name':'Receipts'})['id']
    state.write_text(json.dumps([token,room]))
    print('Ready for iOS share')
else:
    token, room = json.loads(state.read_text())
    prefix = '/api/v1/timelines/'+room+'/'
    messages = request(prefix+'messages?history=timeline&limit=50')['messages'] or []
    assert len(messages)==1, len(messages)
    assert not request('/api/v1/messages?history=timeline&limit=50')['messages']
    raw = request(prefix+'files/'+messages[0]['id'], binary=True)
    original = (Path(__file__).resolve().parent.parent/'sender/assets/Receipt.pdf').read_bytes()
    assert raw==original and messages[0]['file']['name']=='Receipt.pdf'
    print('PASS iOS → Receipts: Receipt.pdf,',len(raw),'bytes',hashlib.sha256(raw).hexdigest(),'Default empty')
