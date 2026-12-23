"""Cross-app smoke test on a fresh emulator, a real loopback Ferry server, and synthetic files."""
from pathlib import Path
import hashlib, json, re, subprocess, time, urllib.request, xml.etree.ElementTree as ET

base = 'http://127.0.0.1:8080'
art = Path('/tmp/share-evidence')
art.mkdir(exist_ok=True)
def request(path, data=None, binary=False):
    headers = {'Content-Type':'application/json', 'X-Ferry-Device-Kind':'android'}
    if path != '/api/v1/access/join':
        headers['Authorization'] = 'Bearer ' + token
    req = urllib.request.Request(base + path, json.dumps(data).encode() if data else None, headers)
    with urllib.request.urlopen(req, timeout=10) as res:
        return res.read() if binary else json.load(res)

def adb(*args):
    return subprocess.check_output(['adb', *args],timeout=30)
def shell(*args):
    return adb('shell',*args).decode()
def capture(name):
    (art / (name + '.png')).write_bytes(adb('exec-out','screencap','-p'))
def find(label):
    end = time.monotonic() + 60
    nodes = []
    while time.monotonic() < end:
        data = shell('uiautomator','dump','/sdcard/window.xml')
        if 'dumped' not in data: continue
        nodes = list(ET.fromstring(shell('cat','/sdcard/window.xml')).iter('node'))
        for n in nodes:
            if label == 'server-field':
                if n.get('class') == 'android.widget.EditText': return n
            elif n.get('text') == label or n.get('content-desc') == label: return n
        time.sleep(.25)
    capture('failure')
    raise AssertionError((label,[(n.get('class'),n.get('text'),n.get('content-desc')) for n in nodes if n.get('text') or n.get('content-desc')]))
def tap(label):
    n = find(label)
    a,b,c,d = map(int,re.findall('[0-9]+',n.get('bounds')))
    shell('input','tap',str((a+c)//2),str((b+d)//2))

def history(prefix):
    return request('/api/v1/'+prefix+'messages?history=timeline&limit=50')['messages'] or []

token = request('/api/v1/access/join',{'device_name':'Share test','password':''})['token']
room = request('/api/v1/timelines',{'name':'Receipts'})['id']
prefix = 'timelines/'+room+'/'
adb('reverse','tcp:8080','tcp:8080')
shell('am','start','-W','-n','com.max1874.ferry/.MainActivity')
tap('server-field')
shell('input','text',base)
shell('input','keyevent','4')
tap('Connect')
for i in range(45):
    if len(request('/api/v1/devices')['devices']) > 1: break
    time.sleep(1)
else:
    capture('connection-failed')
    raise AssertionError('Android did not join')
print('Joined the loopback server')
for kind,target,which in [('pdf','Receipts','cancel'),('pdf','Receipts','send'),('photo','Default','send')]:
    shell('am','start','-W','-n','test.share/.SendActivity','--es','kind',kind)
    find('Choose a timeline')
    assert len(history(prefix)) == (1 if kind == 'photo' else 0)
    assert not history('')
    if which == 'cancel':
        capture('01-choose')
        tap('Cancel')
        assert not history(prefix) and not history('')
        print('Cancel left both timelines empty')
        continue
    tap(target)
    find('Send')
    capture('02-approve-' + kind)
    tap('Send')
    find('Sent to '+target+'.')
    capture('03-confirmed-' + kind)
    tap('Close')
    scope = prefix if kind == 'pdf' else ''
    messages = history(scope)
    assert len(messages) == 1, messages
    file = messages[0]['file']
    name = 'Receipt.pdf' if kind == 'pdf' else 'Photo.png'
    raw = request('/api/v1/'+scope+'files/'+messages[0]['id'],binary=True)
    expected = next(Path('sender').rglob(name)).read_bytes()
    assert file['name'] == name and raw == expected, (file,len(raw),len(expected))
    print('Confirmed',name,target,len(raw),hashlib.sha256(raw).hexdigest())
assert len(history(prefix)) == len(history('')) == 1
print('PASS independent destinations and byte-for-byte downloads')

for kind,target in [('both','Receipts'),('link','Default')]:
    shell('am','start','-W','-n','test.share/.SendActivity','--es','kind',kind)
    find('Choose a timeline')
    assert len(history(prefix)) == (1 if kind == 'both' else 3)
    assert len(history('')) == 1
    tap(target)
    find('Send')
    capture('04-' + kind)
    tap('Send')
    find('Sent to '+target+'.')
    tap('Close')
    if kind == 'both':
        messages = history(prefix)
        assert len(messages) == 3
        pair = [item for item in messages if item.get('batch_id')]
        assert len(pair) == 2 and pair[0]['batch_id'] == pair[1]['batch_id']
        assert sorted(m['file']['name'] for m in pair) == ['Photo.png', 'Receipt.pdf']
        for item in pair:
            expected = Path('sender/assets',item['file']['name']).read_bytes()
            assert request('/api/v1/'+prefix+'files/'+item['id'],binary=True) == expected
        print('PASS two originals in one batch in Receipts')
    else:
        messages = history('')
        assert len(messages) == 2 and [m['text'] for m in messages if m['kind']=='text'] == ['https://example.test/receipt?item=123']
        assert len(history(prefix)) == 3
        print('PASS literal link in Default')
