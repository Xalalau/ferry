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
destinations = ['Receipts']
if sys.argv[1] == 'seed':
    token = request('/api/v1/access/join',{'device_name':'iOS test','password':''})['token']
    rooms = {name: request('/api/v1/timelines',{'name':name})['id'] for name in destinations}
    assert len(set(rooms.values())) == len(destinations)
    state.write_text(json.dumps([token,rooms]))
    print('Ready for iOS share')
else:
    token, rooms = json.loads(state.read_text())
    assert set(rooms) == set(destinations) and len(set(rooms.values())) == len(destinations)
    original = (Path(__file__).resolve().parent.parent/'sender/assets/Receipt.pdf').read_bytes()
    expected = 'fa3a2671f7f4c504682cd8d788bd3c7cf5c30dd5043cb5604503e89fb1de6a23'
    assert hashlib.sha256(original).hexdigest() == expected
    if sys.argv[1] == 'observe':
        import time
        for _ in range(150):
            path = '/api/v1/timelines/'+rooms['Receipts']+'/messages?history=timeline&limit=50'
            try:
                found = request(path)['messages']
            except (OSError, TimeoutError):
                time.sleep(2)
                continue
            if found:
                print('Observed upload in Receipts, checking bytes')
                break
            time.sleep(4)
        else:
            sys.exit('No receipt during observation')
    assert not request('/api/v1/messages?history=timeline&limit=50')['messages']
    print('PASS Default empty')
    failures = []
    for name, room in rooms.items():
        prefix = '/api/v1/timelines/'+room+'/'
        messages = request(prefix+'messages?history=timeline&limit=50')['messages'] or []
        if len(messages) != 1:
            failures.append((name,'expected exactly one receipt',len(messages)))
            continue
        message = messages[0]
        if (message.get('file') or {}).get('name') != 'Receipt.pdf':
            failures.append((name,'wrong file name'))
            continue
        raw = request(prefix+'files/'+message['id'],binary=True)
        if raw != original or hashlib.sha256(raw).hexdigest() != expected:
            failures.append((name,'download differs from original'))
            continue
        print('PASS iOS →',name,'Receipt.pdf,',len(raw),'bytes',hashlib.sha256(raw).hexdigest())
    assert not failures, failures
