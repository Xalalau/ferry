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
def find(label, chooser=False):
    end = time.monotonic() + (30 if chooser else 45)
    expanded = False
    nodes = []
    while time.monotonic() < end:
        data = shell('uiautomator','dump','/sdcard/window.xml')
        if 'dumped' not in data: continue
        nodes = list(ET.fromstring(shell('cat','/sdcard/window.xml')).iter('node'))
        for n in nodes:
            if chooser:
                if n.get('package') in ('com.max1874.ferry','test.share'): continue
                if label not in (n.get('text'),n.get('content-desc')): continue
                bounds = list(map(int,re.findall(r'-?\d+',n.get('bounds',''))))
                if len(bounds) == 4 and bounds[2] > bounds[0] >= 0 and bounds[3] > bounds[1] >= 0:
                    return n
            elif label == 'server-field':
                if n.get('class') == 'android.widget.EditText': return n
            elif n.get('text') == label or n.get('content-desc') == label: return n
        if chooser and not expanded and any('resolver' in n.get('package','') or n.get('package') == 'android' for n in nodes):
            # Expand the Android sharesheet to show apps outside its suggested row.
            width,height = map(int,re.findall(r'(\d+)x(\d+)',shell('wm','size'))[-1])
            shell('input','swipe',str(width//2),str(height*4//5),str(width//2),str(height//5),'350')
            expanded = True
        time.sleep(.25)
    capture('failure')
    raise AssertionError((label,[(n.get('class'),n.get('text'),n.get('content-desc')) for n in nodes if n.get('text') or n.get('content-desc')]))
def tap_node(n):
    a,b,c,d = map(int,re.findall('[0-9]+',n.get('bounds')))
    shell('input','tap',str((a+c)//2),str((b+d)//2))

def tap(label):
    tap_node(find(label))

def choose_ferry(kind):
    shell('am','start','-W','-n','test.share/.SendActivity','--es','kind',kind,'--ez','chooser','true')
    target = find('FerryDrop', chooser=True)
    capture('chooser-' + kind)
    tap_node(target)
    find('Choose a timeline')
    print('Android chooser → FerryDrop',kind)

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
    if kind == 'link':
        choose_ferry(kind)
    else:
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

# Repeat the same source URI through separate, unrestricted system choosers.
default_ids = {m['id'] for m in history('')}
assert len(default_ids) == 2
expected = Path('sender/assets/Receipt.pdf').read_bytes()
for count,kind in enumerate(('caption','clip'), start=3):
    before = {m['id'] for m in history(prefix)}
    assert len(before) == count
    choose_ferry(kind)
    assert {m['id'] for m in history(prefix)} == before
    tap('Receipts')
    tap('Send')
    find('Sent to Receipts.')
    capture('confirmed-' + kind)
    tap('Close')
    messages = history(prefix)
    added = [m for m in messages if m['id'] not in before]
    assert len(messages) == count + 1 and len(added) == 1
    item = added[0]
    assert item['kind'] == 'file' and item['file']['name'] == 'Receipt.pdf' and not item.get('text')
    raw = request('/api/v1/'+prefix+'files/'+item['id'],binary=True)
    assert raw == expected
    assert {m['id'] for m in history('')} == default_ids
    print('PASS',kind,'Receipt.pdf in Receipts',len(raw),'bytes',hashlib.sha256(raw).hexdigest())
assert len(history(prefix)) == 5 and len(history('')) == 2
print('PASS chooser shares and exact counts: Receipts 5, Default 2')
