#!/usr/bin/env python3
"""Synthetic timestamps served by a real pinned Ferry backend, shared by both source roles."""
import hashlib,json,sqlite3,sys,urllib.request,urllib.parse
from pathlib import Path
origin=sys.argv[1].rstrip("/")
output=Path(sys.argv[2]);output.mkdir(parents=True,exist_ok=True)
database=Path(sys.argv[3])
parts=urllib.parse.urlsplit(origin)
if parts.scheme!="http" or parts.hostname!="127.0.0.1" or not parts.port:
    raise SystemExit("Only the disposable loopback fixture is allowed.")
definition={
    "kind":"synthetic-time-display-fixture-v1","default_time_zone":"UTC",
    "joined_device":{"name":"Harbor laptop","created_at":"2026-12-12T00:15:00.125Z"},
    "messages":[
        {"text":"Harbor midnight — 00:15 UTC","created_at":"2026-12-12T00:15:00.125Z"},
        {"text":"Before daylight saving — 06:59 UTC","created_at":"2026-03-08T06:59:00Z"},
        {"text":"After daylight saving — 07:00 UTC","created_at":"2026-03-08T07:00:00Z"}]}
fixture_hash=hashlib.sha256(json.dumps(definition,sort_keys=True,separators=(",",":")).encode()).hexdigest()
def request(path,method="GET",data=None,token=None):
    headers={"Content-Type":"application/json","X-Ferry-Device-Kind":"mac"}
    if token:headers["Authorization"]="Bearer "+token
    body=None if data is None else json.dumps(data).encode()
    with urllib.request.urlopen(urllib.request.Request(origin+path,data=body,headers=headers,method=method),timeout=15) as response:
        payload=response.read(1<<20)
        return json.loads(payload) if payload else None
joined=request("/api/v1/access/join","POST",{"device_name":"Harbor laptop","password":""})
token=joined["token"]
current=request("/api/v1/settings/time-zone",token=token)["time_zone"]
request("/api/v1/settings/time-zone","PUT",{"time_zone":"UTC","expected_time_zone":current},token)
seeded=[]
for item in definition["messages"]:
    message=request("/api/v1/messages/text","POST",{"text":item["text"]},token)
    request("/api/v1/messages/"+message["id"]+"/favorite","PUT",{"favorite":True},token)
    seeded.append({**item,"id":message["id"],"sequence":message["sequence"]})
with sqlite3.connect(database) as db:
    db.execute("UPDATE devices SET created_at=? WHERE id=?",(definition["joined_device"]["created_at"],joined["device"]["id"]))
    for item in seeded:db.execute("UPDATE messages SET created_at=? WHERE id=?",(item["created_at"],item["id"]))
read=request("/api/v1/messages?after=0&limit=50",token=token)
for item in seeded:
    actual=next(message for message in read["messages"] if message["id"]==item["id"])
    if actual["created_at"]!=item["created_at"] or actual["text"]!=item["text"]:
        raise SystemExit("The real API did not preserve a pinned UTC fixture instant.")
receipt={"fixture_sha256":fixture_hash,"definition":definition,"messages":seeded,
         "server_sha":"9c4289fbb9cfaf57b37be27fdf8d347e69e656cf","origin":origin,
         "boundary":"Disposable loopback server and synthetic data; no live account, no physical-device acceptance."}
(output/"seed.json").write_text(json.dumps(receipt,indent=2)+"\n")
print(json.dumps({"seeded_messages":len(seeded),"fixture_sha256":fixture_hash,"server_sha":receipt["server_sha"]}))
