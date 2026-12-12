import datetime,json,subprocess
from pathlib import Path
repo='/tmp/ferry-composer'
def w(*args):
    return subprocess.check_output(['/root/novidades.sh','macaco',*args],cwd=repo,text=True).strip()
base='ce377d0795f7665b83c8f5d5a668a06484d04855'
feature='1a00b17c211d63ee3d056784e1a8725af16044ef'
integration='f77cfb18897acda1811ac5e9c480276f9b9c2cb3'
previous='de76d32af5e707daa8d3dc535145874fa39276d1'
sources={'web':'f63aa276ce872b7deee84d60d201de327ccd61da','android':'208f638ec3bf8e2de6471e7a146ac0ee4d856345','ios':'41246ef5dd709625991d8990d36bd6957f067463'}
proofs={}
for platform,paths in {'web':['internal','cmd','go.mod','go.sum','scripts'],'android':['android'],'ios':['ios']}.items():
    source=sources[platform]
    trees={}
    for path in paths:
        expected=w('rev-parse',source+':'+path)
        assert w('rev-parse',feature+':'+path)==expected,platform+' feature '+path
        assert w('rev-parse',integration+':'+path)==expected,platform+' integration '+path
        trees[path]=expected
    proofs[platform]={'validated_source':source,'trees_or_blobs':trees}
for parent,child in [(base,feature),(feature,integration),(previous,integration),*( (s,feature) for s in sources.values())]:
    subprocess.run(['/root/novidades.sh','macaco','merge-base','--is-ancestor',parent,child],cwd=repo,check=True)
assert w('diff','--name-only',feature,integration)=='compose.xala.yaml'
assert w('rev-parse',previous+':compose.xala.yaml')==w('rev-parse',integration+':compose.xala.yaml')
assert not w('ls-tree','-r','--name-only',feature,'compose.xala.yaml')
assert not w('log','--format=%H',base+'..'+feature,'--','compose.xala.yaml')
assert not w('diff','--name-only',base,feature,'--','.github/workflows')
info={'checked_at':datetime.datetime.now(datetime.timezone.utc).isoformat(),'upstream_baseline':base,'previous_fork_main':previous,'feature_commit':feature,'integration_commit':integration,'main_promotion_status':'pending validation','platform_equivalence':proofs,'fork_only_compose_blob':w('rev-parse',integration+':compose.xala.yaml'),'independent_history_preserved':True,'only_feature_integration_difference':'compose.xala.yaml','workflow_and_evidence_branches_not_merged':True}
out=Path('/tmp/ferry-composer-evidence/integration-equivalence.json')
out.write_text(json.dumps(info,indent=2)+'\n')
print(json.dumps(info,indent=2))
