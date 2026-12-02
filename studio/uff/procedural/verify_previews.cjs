const fs = require('fs');
const path = require('path');
const toolsRoot = process.env.UFF_TOOLS_ROOT || path.join(__dirname, 'node_modules');
const {chromium} = require(path.join(toolsRoot,'@playwright/test'));
const catalog = JSON.parse(fs.readFileSync(path.join(__dirname,'../levels-catalog.json')));
const baseURL = process.env.UFF_PREVIEW_URL || 'http://127.0.0.1:8765/studio/uff/';

(async () => {
  const browser = await chromium.launch({executablePath:'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',headless:true,args:['--enable-webgl','--ignore-gpu-blocklist']});
  let failed = false;
  try {
    for (const level of catalog) {
      const page = await browser.newPage({viewport:{width:1440,height:900}});
      const errors = [];
      page.on('pageerror',e=>errors.push(e.message));
      page.on('response',r=>{if(r.status()>=400)errors.push(`${r.status()} ${r.url()}`)});
      const report = {browser:'Microsoft Edge / Playwright',checks:{},errors};
      try {
        await page.goto(baseURL + level.folder + '/');
        await page.waitForFunction(()=>window.uffPreview?.ready,undefined,{timeout:30000});
        await page.waitForFunction(()=>[...document.querySelectorAll('.layer img')].every(i=>i.complete&&i.naturalWidth>0));
        report.checks.imagesLoaded = true;
        const manifest = await page.evaluate(()=>window.uffPreview.manifest);
        async function state(){return page.evaluate(()=>({...window.uffPreview.player}))}
        async function place(x,y){await page.evaluate(([x,y])=>Object.assign(window.uffPreview.player,{x,y,vy:0,grounded:true,coyote:.1,jumpBuffer:0}),[x,y])}
        await page.keyboard.down('KeyD');
        await page.waitForFunction(()=>window.uffPreview.player.x>1,undefined,{timeout:6000});
        await page.keyboard.up('KeyD');
        report.checks.runRight = (await state()).x > 1;
        await page.keyboard.down('KeyA');
        await page.waitForFunction(()=>window.uffPreview.player.x<0,undefined,{timeout:6000});
        await page.keyboard.up('KeyA');
        report.checks.runLeft = (await state()).x < 0;
        const ramps = [];
        for (const ramp of manifest.level.ramps) {
          await place(ramp.x-1,ramp.low+0.25);
          await page.keyboard.down('KeyD');
          await page.waitForFunction(x=>window.uffPreview.player.x>x,ramp.x+2.4,{timeout:6000});
          await page.keyboard.up('KeyD');
          await page.waitForTimeout(60);
          const p = await state();
          ramps.push({x:ramp.x,passed:Math.abs(p.y-ramp.high)<.06&&p.grounded,state:p});
        }
        report.checks.ramps = ramps.every(r=>r.passed);
        report.ramps = ramps;
        const gaps = [];
        for (const gap of manifest.level.gaps) {
          await place(gap.left-.7,gap.height);
          await page.keyboard.down('KeyD');
          await page.keyboard.press('Space');
          await page.waitForFunction(x=>window.uffPreview.player.x>x,gap.right+.7,{timeout:6000});
          await page.keyboard.up('KeyD');
          await page.waitForTimeout(800);
          const p = await state();
          gaps.push({left:gap.left,right:gap.right,passed:p.x>gap.right&&Math.abs(p.y-gap.height)<.06&&p.grounded,state:p});
        }
        report.checks.gaps = gaps.every(g=>g.passed);
        report.gaps = gaps;
        await place(9,-6);
        await page.waitForFunction(()=>window.uffPreview.player.x===-1,undefined,{timeout:3000});
        report.checks.respawn = (await state()).y === 0;
        await place(7.3,0);
        await page.waitForTimeout(700);
        await page.screenshot({path:path.join(__dirname,'..',level.folder,'previews/playable-preview.png')});
        await page.setViewportSize({width:390,height:844});
        await page.waitForTimeout(180);
        report.checks.mobileLayout = await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth);
        const start = (await state()).x;
        await page.locator('[data-key="ArrowRight"]').dispatchEvent('pointerdown',{pointerId:1,pointerType:'touch'});
        await page.waitForTimeout(200);
        await page.locator('[data-key="ArrowRight"]').dispatchEvent('pointerup',{pointerId:1,pointerType:'touch'});
        report.checks.mobileInput = (await state()).x > start;
        report.checks.noRuntimeErrors = errors.length === 0;
      } catch (error) {
        report.failure = error.message;
        failed = true;
      }
      if (Object.values(report.checks).some(v=>v===false)) failed = true;
      fs.writeFileSync(path.join(__dirname,'..',level.folder,'qa-preview.json'),JSON.stringify(report,null,2));
      console.log(level.folder,JSON.stringify(report.checks),report.failure||'');
      await page.close();
    }
  } finally {
    await browser.close();
  }
  if (failed) process.exitCode = 1;
})().catch(e=>{console.error(e);process.exitCode=1});
