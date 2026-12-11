"""Read-only source and evidence checks for the corrected upstream comparison.
Every Git call uses the user-selected novidades.sh manager.
"""
from pathlib import Path
import subprocess,json,re,hashlib,datetime,sys
repo=Path('/tmp/ferry-integration')
out=Path('/tmp/ferry-upstream-source-provenance.json')
baseline='bb9542c4a40dd1cc179cfa3e979c01d271252a7e'
visual='9a40db44071f7637cbba4bba128ca1de607f0b1c'
candidate='b08003db61f3019f43df45032cdf825549a10b6e'
web_source='53947e79762ab41d9c8f1205ba6e7c6485f88912'
prior='b08d98968705ebae18c9348efaa1caf7b98b046a'
def git(*args):
 return subprocess.check_output(['/root/novidades.sh','macaco',*args],cwd=repo,text=True).strip()
def ancestor(a,b):
 return subprocess.run(['/root/novidades.sh','macaco','merge-base','--is-ancestor',a,b],cwd=repo,check=False).returncode==0
for value in [baseline,visual,candidate,prior]:
 assert git('rev-parse',value+'^{commit}')==value
diff=git('diff','--name-only',visual,candidate).splitlines()
assert diff==['compose.xala.yaml'],diff
compose=git('rev-parse',candidate+':compose.xala.yaml')
assert compose=='8ac3d3e19085ddbacb1023fc64cbf06d48b5d58c'
assert git('rev-parse',prior+':compose.xala.yaml')==compose
assert not git('ls-tree',visual,'--','compose.xala.yaml')
assert not git('ls-tree',baseline,'--','compose.xala.yaml')
assert not git('log',visual,'--format=%H','--','compose.xala.yaml')
ancestry=[{'ancestor':a,'descendant':b,'passed':ancestor(a,b)} for a,b in
 [(prior,candidate),(visual,candidate),(baseline,visual),(git('rev-parse','c8f52f9'),visual),(git('rev-parse','a7401a6'),candidate)]]
assert all(row['passed'] for row in ancestry)
trees={}
for platform,folder in [('web','internal/webui'),('android','android'),('ios','ios')]:
 trees[platform]={phase:git('rev-parse',sha+':'+folder) for phase,sha in [('before',baseline),('visual',visual),('after',candidate)]}
 assert trees[platform]['visual']==trees[platform]['after']
oldweb='4a0c2a12a9810a263dcb8234e38cb9d513792b2d'
oldgo='d91c1c23d083c00337b069b0a02b194fbb00aa67'
assert not git('diff','--name-only',oldweb,candidate,'--','cmd','internal','scripts','go.mod','go.sum')
assert not git('diff','--name-only',oldgo,candidate,'--','cmd','internal','go.mod','go.sum')
captures={}
for phase,sha in [('before',baseline),('after',web_source)]:
 root=Path('/tmp/ferry-web-upstream-comparison')/phase
 receipt=json.loads((root/'capture-receipt.json').read_text())
 assert receipt['sourceSha']==sha and receipt['phase']==phase
 assert len(receipt['captures'])==80 and not receipt['pageErrors']
 for row in receipt['captures']:
  assert row['sourceSha']==sha and row['phase']==phase
  assert hashlib.sha256((root/row['path']).read_bytes()).hexdigest()==row['sha256']
 captures[phase]={'sourceSha':sha,'count':80,'harnessSha256':receipt['harnessSha256'],
  'receiptSha256':hashlib.sha256((root/'capture-receipt.json').read_bytes()).hexdigest()}
assert captures['before']['harnessSha256']==captures['after']['harnessSha256']
files=['AGENTS.md','AGENTS.zh-Hans.md','README.md','README.zh-Hans.md','CONTRIBUTING.md','CONTRIBUTING.zh-Hans.md','docs/design-system.md','docs/design-system.zh-Hans.md']
checked=0
for name in files:
 p=repo/name
 for target in re.findall(r'\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)',p.read_text()):
  if re.match(r'^[a-zA-Z][a-zA-Z0-9+.-]*:',target) or target.startswith('#'):continue
  local=target.split('#')[0]
  if not local:continue
  assert (p.parent/local).exists(),(name,target)
  checked+=1
record={
 'schema':1,'checkedAt':datetime.datetime.now(datetime.timezone.utc).isoformat(),
 'comparison':'unmodified upstream versus final visual implementation',
 'baseline':{'repository':'max1874/ferry','ref':'main','sourceSha':baseline},
 'visual':{'repository':'Xalalau/ferry','ref':'feat/balanced-themes','sourceSha':visual},
 'candidate':{'repository':'Xalalau/ferry','ref':'work/ferry-main-integration','sourceSha':candidate},
 'priorMain':prior,'ancestry':ancestry,'platformTrees':trees,
 'visualCandidateDifferences':diff,
 'forkOnlyCompose':{'blob':compose,'unchangedFromPriorMain':True,'absentFromVisualTreeAndHistory':True,'absentFromUpstream':True},
 'reusedValidation':{
  'web':{'executedSource':oldweb,'sameCompleteInputs':['cmd','internal','scripts','go.mod','go.sum'],'sourceEquivalent':True,'cases':53},
  'go':{'executedSource':oldgo,'sameCompleteInputs':['cmd','internal','go.mod','go.sum'],'sourceEquivalent':True}
 },
 'newWebCaptures':captures,'documentation':{'sourceSha':candidate,'files':files,'relativeLinksChecked':checked,'brokenLinks':[]},
 'mainPromotion':'pending'
}
record['executedAfterSources'] = {'web': web_source, 'android': web_source}
ios_path=Path('/tmp/ferry-screenshots/.github/pr-assets/balanced-themes/upstream-comparison-2026-12-11/ios/validation.json')
ios=json.loads(ios_path.read_text())
assert ios['result']=='passed' and ios['source_integrity_passed'] and ios['published_hashes_verified']
assert ios['sources']['candidate_sha']==candidate and ios['sources']['visual_sha']==visual
assert ios['sources']['upstream_sha']==baseline and ios['sources']['ios_tree_sha']==trees['ios']['after']
assert ios['before']['capture_acceptance']=='passed' and ios['before']['workflow_result']=='failure'
assert ios['after']['capture_acceptance']=='passed' and ios['after']['workflow_result']=='success'
assert ios['run']['id']==48831298997 and ios['run']['workflow_sha']=='76c2c9dfb54135ae3eade17cb23ccf0c2b00be6d'
assert len(ios['after']['executed_test_methods'])==6 and ios['after']['composer_guard_count']==6 and ios['after']['brand_guard_count']==4
record['executedAfterSources']['ios']=candidate
record['platformTrees']['ios']['executedAfter']=git('rev-parse',candidate+':ios')
record['iosAcceptance']={
 'receipt':'ios/validation.json','receiptSha256':hashlib.sha256(ios_path.read_bytes()).hexdigest(),
 'finalRun':ios['run'],'coverage':ios['coverage'],
 'beforeCaptureAcceptance':ios['before']['capture_acceptance'],
 'beforeWorkflowResult':ios['before']['workflow_result'],
 'afterCaptureAcceptance':ios['after']['capture_acceptance'],
 'afterWorkflowResult':ios['after']['workflow_result']
}
for platform,folder in [('web','internal/webui'),('android','android')]:
 assert git('rev-parse',web_source+':'+folder)==trees[platform]['after']
 record['platformTrees'][platform]['executedAfter']=git('rev-parse',web_source+':'+folder)
if '--verify-main-promotion' in sys.argv:
 remote=git('ls-remote','origin','refs/heads/main').split()[0]
 assert remote==candidate, ('Remote main must be the accepted candidate',remote)
 record['mainPromotion']={'passed':True,'remoteMain':remote,'priorMainPreserved':ancestor(prior,remote)}
out.write_text(json.dumps(record,indent=2)+'\n')
print(json.dumps({'output':str(out),'sourceIdentities':'passed','webImagesVerified':160,'relativeDocumentationLinks':checked,'forkOnlyCompose':'preserved'}))
