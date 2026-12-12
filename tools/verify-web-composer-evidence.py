import hashlib,json
from pathlib import Path
root=Path('/tmp/ferry-composer-evidence')
r=root/'web'
b=json.loads((r/'before/manifest.json').read_text())
a=json.loads((r/'after/manifest.json').read_text())
assert b['source_commit']=='ce377d0795f7665b83c8f5d5a668a06484d04855'
assert a['source_commit']=='96a9851f4b159e5ca2e718c214f866875dbd1f61'
assert len(a['images'])==len(b['images'])==16
checks=[]
for role,m in [('before',b),('after',a)]:
    build=json.loads((root/(role+'-build.json')).read_text())
    for key in ['source_commit','assets_tree','binary_sha256']: assert m[key]==build[key]
    assert hashlib.sha256((root/'bin'/('ferry-'+role)).read_bytes()).hexdigest()==m['binary_sha256']
    for im in m['images']:
        assert hashlib.sha256((r/role/im['name']).read_bytes()).hexdigest()==im['sha256']
        assert not im['overflow'] and im['sameEditor']
for before,after in zip(b['images'],a['images']):
    assert before['name']==after['name']
    assert before['editor']['style']==after['editor']['style'], after['name']+' editor style'
    assert before['composer']['style']==after['composer']['style'], after['name']+' composer style'
    assert [x['style'] for x in before['buttons']]==[x['style'] for x in after['buttons']], after['name']+' control style'
    narrow=after['viewport']['width']==390
    focused=after['editor']['focused']
    if not narrow or focused:
        assert before['editor']['rect']==after['editor']['rect'], after['name']+' editor geometry'
        assert before['composer']['rect']==after['composer']['rect'], after['name']+' composer geometry'
        assert [x['rect'] for x in before['buttons']]==[x['rect'] for x in after['buttons']], after['name']+' control geometry'
    else:
        assert after['composer']['rect']['height'] < before['composer']['rect']['height'], after['name']+' did not fold'
        assert all(abs(x['rect']['bottom']-after['editor']['rect']['bottom'])<=1 for x in after['buttons'])
        assert after['editor']['usableWidth'] >=44
    checks.append({'name':after['name'],'before_height':before['composer']['rect']['height'],'after_height':after['composer']['rect']['height'],'focused':focused})
summary={'baseline':b['source_commit'],'candidate':a['source_commit'],'png_count':32,'visual_styles_identical':True,'wide_and_focused_geometry_identical':True,'checks':checks}
(r/'comparison.json').write_text(json.dumps(summary,indent=2)+'\n')
print(json.dumps({k:v for k,v in summary.items() if k!='checks'}))
