// Real local Ferry capture matrix. Run with FERRY_BIN, FERRY_REPO and FERRY_SCREENSHOTS.
const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs/promises');
const path=require('node:path');
const {startFixture,sendText}=require(path.join(process.env.FERRY_REPO,'scripts/web-test-fixture.cjs'));
test('paired light and dark surfaces from the running Ferry app',async t=>{
  const {page,peer,errors}=await startFixture(t,null,null,{
    contextOptions:{colorScheme:'light',reducedMotion:'reduce',locale:'en-US'},
  });
  const out=process.env.FERRY_SCREENSHOTS;
  await fs.mkdir(out,{recursive:true});
  await sendText(peer,'Shared from another device: the notes and files stay together.');
  await sendText(page,'Notes for the crossing\n\nA calm workspace for **text and files**. [Ferry guide](https://example.invalid/ferry)');
  await page.locator('#messages article:not(.is-current-device)').waitFor();
  const draft='Keep this draft while changing theme.';
  const checks=[],images=[];
  async function settled(){
    await page.evaluate(async()=>{await document.fonts.ready;for(let i=0;i<3;i++)await new Promise(requestAnimationFrame)});
  }
  async function shot(mode,scene){
    await settled();
    const overflow=await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth);
    assert.equal(overflow,false,mode+' '+scene+': horizontal overflow');
    const file=mode+'-'+scene+'.png';
    await page.screenshot({path:path.join(out,file),animations:'disabled'});
    images.push(file);
  }
  for(const mode of ['light','dark']){
    await page.setViewportSize({width:1280,height:840});
    await page.locator('#settings-button').click();
    await page.locator('#theme').selectOption(mode);
    await page.locator('#timeline-button').click();
    await page.waitForFunction(mode=>document.documentElement.dataset.theme===mode,mode);
    await page.locator('#text').fill(draft);
    await page.locator('#text').evaluate(e=>{window.reviewEditor=e;e.setSelectionRange(5,15)});
    await page.locator('#timeline-button').focus();
    await shot(mode,'01-timeline');
    await page.locator('#text').focus();
    await shot(mode,'02-composer-focus');
    const composer=await page.locator('#text').evaluate(e=>({
      draft:e.value,same:e===window.reviewEditor,focused:document.activeElement===e,
      border:getComputedStyle(e).borderTopWidth,background:getComputedStyle(e).backgroundColor,
      outline:getComputedStyle(e).outlineWidth,
    }));
    assert.equal(composer.draft,draft);assert.equal(composer.same,true);
    assert.equal(composer.focused,true);assert.equal(composer.border,'0px');
    await page.locator('#expiry-button').click();
    await shot(mode,'03-expiry-selection');
    await page.locator('#expiry-button').click();
    await page.locator('#chat-more').click();
    await shot(mode,'04-action-menu');
    await page.locator('#chat-more').click();
    await page.locator('#messages article.is-current-device .message-body').last().click({button:'right'});
    await shot(mode,'05-message-menu');
    await page.keyboard.press('Escape');
    await page.locator('#file').setInputFiles({name:'Crossing-notes.txt',mimeType:'text/plain',buffer:Buffer.from('Synthetic Ferry visual review file.\n')});
    await page.locator('#attachment-queue .file-chip').waitFor();
    await shot(mode,'06-queue');
    await page.locator('#attachment-queue .remove-file').click();
    await page.locator('#settings-button').click();
    await page.locator('#profile-name:enabled').waitFor();
    await shot(mode,'07-settings');
    await page.locator('#settings-timeline').scrollIntoViewIfNeeded();
    await shot(mode,'08-settings-sending');
    await page.locator('#theme').focus();
    await shot(mode,'09-field-focus');
    await page.locator('#tags-button').click();
    await page.locator('#tag-add').click();
    await page.locator('#tag-name').fill('Crossing');
    await shot(mode,'10-dialog');
    await page.locator('#tag-editor-cancel').click();
    await page.locator('#timeline-button').click();
    await page.setViewportSize({width:390,height:844});
    await shot(mode,'11-mobile-timeline');
    await page.locator('#text').focus();
    await shot(mode,'12-mobile-composer-focus');
    await page.setViewportSize({width:320,height:760});
    await shot(mode,'13-narrow-timeline');
    assert.equal(await page.locator('#text').inputValue(),draft);
    await page.setViewportSize({width:1280,height:840});
    checks.push({mode,composer});
  }
  assert.deepEqual(errors,[]);
  await fs.writeFile(path.join(out,'capture-receipt.json'),JSON.stringify({
    method:'Real Chromium browser, local Go server, production assets; synthetic content',
    source:process.env.FERRY_SOURCE_SHA||null,images,checks,pageErrors:errors,physicalDeviceAcceptance:false
  },null,2)+'\n');
});
