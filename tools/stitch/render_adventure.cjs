// Render the original Stitch CSS and SVG as transparent Godot textures.
// Requires Node.js, Playwright and Chromium. Run from the repository root.
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const root = process.cwd();
const scale = 1080 / 390;
const pad = 64;
// Logical sizes used by the Godot controls. CSS uses the Stitch 390px viewport.
const components = {
  header: [1000, 210, 'header', 0],
  stage: [1000, 245, 'cozy-surface', 24],
  health: [480, 150, 'cozy-surface', 16],
  skills: [1000, 270, 'cozy-surface', 24],
  nav: [1000, 147, 'cozy-surface', 24],
  control: [300, 68, 'btn-cozy-pill', 999],
  control_active: [300, 68, 'btn-cozy-coral', 999],
  small: [165, 42, 'btn-cozy-pill', 999],
  icon: [80, 80, 'btn-cozy-icon', 999],
  avatar: [96, 96, 'cozy-well avatar-well', 999],
  status_combat: [235, 44, 'status-combat', 999],
  status_neutral: [235, 44, 'status-neutral', 999],
  skill: [230, 135, 'skill-cozy-tile', 16],
  skill_active: [230, 135, 'btn-cozy-coral', 16],
  skill_disabled: [230, 135, 'skill-cozy-disabled', 16],
  tab: [182, 121, 'btn-cozy-coral', 16],
};
(async () => {
  const browser = await chromium.launch({ ...(process.env.CHROMIUM ? {executablePath:process.env.CHROMIUM} : {}), headless:true, args:['--no-sandbox'] });
  const page = await browser.newPage({ viewport:{width:1200,height:500}, deviceScaleFactor:1 });
  await page.goto('file://' + path.join(root, 'tools/stitch/adventure_components.html'));
  for (const [name, [w,h,cls,radius]] of Object.entries(components)) {
    await page.setViewportSize({width:w+pad*2,height:h+pad*2});
    await page.evaluate(({w,h,cls,radius,scale,pad}) => {
      const a = document.querySelector('#anchor');
      a.style.left = pad+'px'; a.style.top = pad+'px';
      const e = document.querySelector('#component');
      e.className=cls; e.style.cssText=''; e.innerHTML='';
      e.style.width=(w/scale)+'px'; e.style.height=(h/scale)+'px';
      e.style.zoom=scale;
      if(radius) e.style.borderRadius=radius+'px';
      if(cls==='header') e.append(document.querySelector('#header').content.cloneNode(true));
    },{w,h,cls,radius,scale,pad});
    await page.screenshot({path:path.join(root,'ui/adventure/stitch',name+'.png'),omitBackground:true});
  }
  for (const [name,w,h,background] of [
    ['amber_fill',512,16,'linear-gradient(90deg,#F5A623,#FFD27D)'],
    ['mint_fill',512,16,'linear-gradient(90deg,#22C55E,#4ADE80)'],
    ['well',512,20,'#071922']
  ]) {
    await page.setViewportSize({width:w,height:h});
    await page.setContent('<style>html,body{margin:0;background:transparent}div{width:100vw;height:100vh;border-radius:999px;background:'+background+';'+(name==='well'?'border:1px solid rgba(90,181,174,.16);box-sizing:border-box;box-shadow:inset 0 1.5px 3px rgba(2,8,12,.55)':'')+'}</style><div></div>');
    await page.screenshot({path:path.join(root,'ui/adventure/stitch',name+'.png'),omitBackground:true});
  }
  fs.writeFileSync(path.join(root,'ui/adventure/stitch/README.txt'),
    'Rendered from Stitch CSS/SVG with tools/stitch/render_adventure.cjs.\nEach texture has 64 Godot units of transparent shadow padding per side.\n');
  await browser.close();
})().catch(e => { console.error(e); process.exit(1); });
