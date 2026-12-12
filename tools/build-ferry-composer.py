import subprocess,json,hashlib
from pathlib import Path
out=Path('/tmp/ferry-composer-evidence')
(out/'bin').mkdir(parents=True,exist_ok=True)
for role,repo in [('before','/tmp/ferry-composer-before'),('after','/tmp/ferry-composer')]:
    def w(*a):return subprocess.check_output(['/root/novidades.sh','macaco',*a],cwd=repo,text=True).strip()
    assert not w('status','--porcelain')
    source=w('rev-parse','HEAD')
    with (out/(role+'-build.log')).open('w') as log:
        subprocess.run(['go','build','-buildvcs=false','-o',str(out/'bin'/('ferry-'+role)),'./cmd/ferry'],cwd=repo,stdout=log,stderr=subprocess.STDOUT,check=True)
    info={'role':role,'source_commit':source,'assets_tree':w('rev-parse','HEAD:internal/webui/assets'),'go':subprocess.check_output(['go','version'],text=True).strip(),'binary_sha256':hashlib.sha256((out/'bin'/('ferry-'+role)).read_bytes()).hexdigest(),'command':'go build -buildvcs=false'}
    (out/(role+'-build.json')).write_text(json.dumps(info,indent=2)+'\n')
    print(json.dumps(info),flush=True)
