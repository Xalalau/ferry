#!/usr/bin/env python3
"""Small public-data fixture for native composer captures; no credentials leave the fixture process."""
import json,sys,urllib.request,urllib.parse
from pathlib import Path
origin=sys.argv[1].rstrip('/')
output=Path(sys.argv[2]); output.mkdir(parents=True,exist_ok=True)
parts=urllib.parse.urlsplit(origin)
if parts.scheme!='http' or parts.hostname!='127.0.0.1' or not parts.port:
    raise SystemExit('A disposable loopback Ferry server is required.')
def request(path,method='GET',data=None,content_type='application/json',token=None):
    if data is not None and not isinstance(data,bytes): data=json.dumps(data).encode()
    headers={'Content-Type':content_type,'X-Ferry-Device-Kind':'mac'}
    if token: headers['Authorization']='Bearer '+token
    req=urllib.request.Request(origin+path,data=data,headers=headers,method=method)
    with urllib.request.urlopen(req,timeout=15) as response:
        payload=response.read(2**20)
        return json.loads(payload) if payload else None
joined=request('/api/v1/access/join','POST',{'device_name':'Harbor laptop','password':''})
token=joined['token']
tag=request('/api/v1/tags','POST',{'name':'Work','color':'blue','scope':'all'},token=token)
payload=b'Synthetic checklist for the Ferry result-actions review.\n'
boundary='ferry-result-actions'
multipart=(('--'+boundary+'\r\nContent-Disposition: form-data; name="file"; filename="harbor-checklist.txt"\r\nContent-Type: text/plain\r\n\r\n').encode()+payload+('\r\n--'+boundary+'--\r\n').encode())
messages=[request('/api/v1/messages/file','POST',multipart,'multipart/form-data; boundary='+boundary,token)]
for text in ['Unrelated original','Harbor alpha','Harbor beta']:
    messages.append(request('/api/v1/messages/text','POST',{'text':text},token=token))
chosen=messages[-2:]
for message in chosen: request('/api/v1/messages/'+message['id']+'/favorite','PUT',{'favorite':True},token=token)
request('/api/v1/messages/tags','POST',{'message_ids':[m['id'] for m in chosen],'add':[tag['id']],'remove':[]},token=token)
destination=request('/api/v1/timelines','POST',{'name':'Work destination'},token=token)
receipt={'origin':origin,'fixture_kind':'synthetic','messages':[{'id':m['id'],'sequence':m['sequence'],'kind':m['kind'],'text':m.get('text'),'file':(m.get('file') or {}).get('name')} for m in messages],'tag':tag,'destination':destination,'file_bytes':len(payload)}
(output/'seed.json').write_text(json.dumps(receipt,indent=2)+'\n')
print(json.dumps({'seeded_messages':len(messages),'favorite_messages':2,'tagged_messages':2,'fixture_kind':'synthetic'}))
