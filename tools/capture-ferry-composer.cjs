const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const path = require('node:path');
const crypto = require('node:crypto');
const {startFixture,sendText}=require('/tmp/ferry-composer/scripts/web-test-fixture.cjs');
const role=process.argv[2];
if (!['before','after'].includes(role)) throw Error('role required');
const root='/tmp/ferry-composer-evidence';
const out=path.join(root,'web',role);
const draft='Keep this draft.\nContinue the same message.\nNothing is sent by resizing.';
async function settled(page) {
  await page.evaluate(async()=>{await document.fonts.ready;for(let i=0;i<6;i++)await new Promise(requestAnimationFrame);});
}
async function frame(page) {
  await settled(page);
  return page.evaluate(()=>{
    const editor=document.querySelector('#text');
    const rect=e=>e.getBoundingClientRect().toJSON();
    const style=e=>{
      const s=getComputedStyle(e);
      return Object.fromEntries(['backgroundColor','color','borderTopColor','borderTopWidth','borderRadius','fontFamily','fontSize','lineHeight','paddingTop','paddingRight','paddingBottom','paddingLeft','boxShadow','minHeight','maxHeight'].map(k=>[k,s[k]]));
    };
    const composer=document.querySelector('#composer');
    return {
      viewport:{width:innerWidth,height:innerHeight,scale:devicePixelRatio},
      theme:document.documentElement.dataset.theme,layout:composer.className,
      editor:{rect:rect(editor),style:style(editor),focused:document.activeElement===editor,
        value:editor.value,selection:[editor.selectionStart,editor.selectionEnd],usableWidth:editor.clientWidth-parseFloat(getComputedStyle(editor).paddingLeft)-parseFloat(getComputedStyle(editor).paddingRight)},
      composer:{rect:rect(composer),style:style(composer)},row:rect(document.querySelector('.composer-row')),
      buttons:['attach','expiry-button','voice-record','send'].map(id=>document.getElementById(id)).filter(e=>e.offsetWidth).map(e=>({id:e.id,rect:rect(e),style:style(e)})),
      overflow:document.documentElement.scrollWidth>innerWidth,
      sameEditor:!window.captureEditor||window.captureEditor===editor,
    };
  });
}
(async()=>{
  await fs.mkdir(out,{recursive:true});
  const provenance=JSON.parse(await fs.readFile(path.join(root,role+'-build.json'),'utf8'));
  const bin=await fs.readFile(process.env.FERRY_BIN);
  assert.equal(crypto.createHash('sha256').update(bin).digest('hex'),provenance.binary_sha256);
  const cleanups=[];const t={after(fn){cleanups.push(fn);}};
  const manifest={role,source_commit:provenance.source_commit,assets_tree:provenance.assets_tree,binary_sha256:provenance.binary_sha256,renderer:'Production embedded Web UI in Chromium, Patchright, Linux, device scale 1',captured_at:new Date().toISOString(),images:[]};
  try {
    const {page,errors}=await startFixture(t,null,null,{contextOptions:{viewport:{width:390,height:840},reducedMotion:'reduce',locale:'en-US',timezoneId:'UTC',hasTouch:true},launchArgs:['--no-sandbox']});
    await page.bringToFront();
    await sendText(page,'A compact composer leaves more room for your messages.');
    await sendText(page,'The same draft stays ready when you return to writing.');
    const input=page.locator('#text');
    await input.evaluate(e=>window.captureEditor=e);
    const blur=async()=>{await page.locator('.message-text').first().click();await settled(page);};
    const shot=async(theme,width,state)=>{
      const name=theme+'-'+width+'-'+state+'.png';
      const box=await frame(page);
      assert.equal(box.theme,theme);
      assert.equal(box.viewport.width,width);
      assert.equal(box.overflow,false);
      assert.equal(box.sameEditor,true);
      const bytes=await page.screenshot({path:path.join(out,name),animations:'disabled'});
      manifest.images.push({name,state,...box,sha256:crypto.createHash('sha256').update(bytes).digest('hex')});
    };
    for(const theme of ['light','dark']){
      await page.locator('#settings-button').click();
      await page.locator('#theme').selectOption(theme);
      await page.locator('#timeline-button').click();
      await page.waitForFunction(value=>document.documentElement.dataset.theme===value,theme);
      for(const width of [390,1280]){
        await page.setViewportSize({width,height:840});
        await input.fill('');
        await blur();
        await shot(theme,width,'idle-empty');
        await input.click();
        await shot(theme,width,'focused-empty');
        await input.fill(draft);
        await shot(theme,width,'focused-draft');
        await input.evaluate(e=>e.setSelectionRange(5,14));
        await blur();
        assert.equal(await input.inputValue(),draft);
        await shot(theme,width,'idle-draft');
      }
    }
    assert.deepEqual(errors,[]);
    manifest.console_errors=errors;
    await fs.writeFile(path.join(out,'manifest.json'),JSON.stringify(manifest,null,2)+'\n');
    console.log(JSON.stringify({role,source:manifest.source_commit,count:manifest.images.length,manifest:path.join(out,'manifest.json')}));
  } finally {for(const cleanup of cleanups.reverse())await cleanup();}
})().catch(e=>{console.error(e);process.exitCode=1;});
