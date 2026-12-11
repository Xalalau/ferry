#!/usr/bin/env python3
"""Small synthetic loopback fixture; never joins an operator server or prints its token."""
import json,struct,sys,urllib.request,urllib.parse,zlib
from pathlib import Path

origin=sys.argv[1].rstrip('/')
output=Path(sys.argv[2])
parts=urllib.parse.urlsplit(origin)
if parts.scheme!='http' or parts.hostname!='127.0.0.1' or not parts.port:
    raise SystemExit('A disposable loopback Ferry server is required.')
output.mkdir(parents=True,exist_ok=True)

def request(path,method='GET',data=None,content_type='application/json',token=None):
    if data is not None and not isinstance(data,bytes):
        data=json.dumps(data).encode()
    headers={'Content-Type':content_type,'X-Ferry-Device-Kind':'mac'}
    if token: headers['Authorization']='Bearer '+token
    req=urllib.request.Request(origin+path,data=data,headers=headers,method=method)
    with urllib.request.urlopen(req,timeout=15) as response:
        payload=response.read(2**20)
        return json.loads(payload) if payload else None

def png(width,height):
    raw=bytearray()
    for y in range(height):
        raw.append(0)
        for x in range(width):
            if y<height*.55:
                raw.extend((225-int(x/width*20),215+int(y/height*20),195+int(x/width*30)))
            elif x<width*.35 and y<height*.75:
                raw.extend((62,93,104))
            else:
                raw.extend((80+int(y/height*20),148+int(x/width*20),165))
    def chunk(kind,data):
        return struct.pack('>I',len(data))+kind+data+struct.pack('>I',zlib.crc32(kind+data)&0xffffffff)
    return b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',width,height,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(raw,9))+chunk(b'IEND',b'')

joined=request('/api/v1/access/join','POST',{'device_name':'Dock laptop','password':''})
token=joined['token']
messages=[]
messages.append(request('/api/v1/messages/text','POST',{'text':'## Crossing checklist\n\n> Keep the original files.\n\n- Boarding pass\n- Ferry timetable'},token=token))
image=png(240,144)
(output/'theme-harbor.png').write_bytes(image)
boundary='ferry-theme-fixture'
multipart=(('--'+boundary+'\r\nContent-Disposition: form-data; name="file"; filename="theme-harbor.png"\r\nContent-Type: image/png\r\n\r\n').encode()+image+('\r\n--'+boundary+'--\r\n').encode())
messages.append(request('/api/v1/messages/file','POST',multipart,'multipart/form-data; boundary='+boundary,token))
messages.append(request('/api/v1/messages/text','POST',{'text':'Ready at the pier.','reply_to':messages[0]['id']},token=token))
request('/api/v1/messages/'+messages[-1]['id']+'/favorite','PUT',{'favorite':True},token=token)
timeline=request('/api/v1/timelines','POST',{'name':'Travel'},token=token)
(output/'ios-theme-fixture.txt').write_text('Synthetic Ferry theme review file. Nothing private.\n')
receipt={'origin':origin,'messages':[{'id':m['id'],'kind':m['kind']} for m in messages],
         'timeline':timeline,'image_bytes':len(image),'fixture_kind':'synthetic'}
(output/'seed.json').write_text(json.dumps(receipt,indent=2)+'\n')
print(json.dumps({'seeded_messages':len(messages),'image_bytes':len(image),'extra_timeline':'Travel'}))
