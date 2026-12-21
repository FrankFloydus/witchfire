"""Check every registration, animation variant and the two-tab fitting workflow."""
import json
import os
from pathlib import Path
import sys
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "proof/hand_axes/night"
CHECK = r"""() => {
  const legends=[...designIndex.values()].filter(d=>d.rarity==='legendary');
  const stats={loops:0,rolled:0,registered:0,hidden:0};
  if(legends.length!==95)throw Error('Missing designs');
  for(const {id} of legends){
    if(relics.legacy(id))continue;
    const fx=relics.effect(id);
    for(const variant of ['motion','glow']){
      const phases=new Set();
      for(let i=0;i<24;i++)phases.add(relics.tile(id,i,variant).toDataURL());
      if(phases.size<2)throw Error('Static '+id+' '+variant);
      stats.loops++;
    }
    if(!robeNames.includes(id))continue;
    const c=surface(707,400).getContext('2d',{willReadFrequently:true});
    const {image}=gear.cloth('rest-left',id,false,fitting('rest-left',id,true));
    const a=image.getContext('2d').getImageData(0,0,707,400).data;
    for(const roll of [-60,-45,45,60]){
      const transform=relics.sleeve(id,[1,0,0,1,0,0],roll);
      c.setTransform(...transform);
      for(const i of [0,6,12,18])c.drawImage(relics.tile(id,i,'glow',roll),0,0,1,1);
      const rgba=c.getImageData(0,0,707,400).data;
      let lit=0;
      for(let k=3;k<rgba.length;k+=4){
        if(rgba[k]<=35)continue;
        if(a[k]<128)throw Error('Outside sleeve '+id+' '+roll);
        lit++;
      }
      if(!lit)throw Error('Invisible at roll '+id+' '+roll);
      c.resetTransform();c.clearRect(0,0,707,400);
      stats.rolled++;
    }
  }
  const c=surface(1254,1254).getContext('2d');
  for(const pose of ids){
    const side=pose.split('-')[1];
    for(const slot of slotNames){
      for(const d of slot==='cuff'?lootCuffs:lootRings){
        if(d.rarity!=='legendary')continue;
        gear.setStyle(side,slot,d.id);
        const f=fitting(pose,slot);
        const matrix=gear.renderSlot(c,pose,slot);
        const visible=!f.hidden&&Math.cos(f.roll*deg)>.015;
        if(visible!==Boolean(matrix)||matrix&&!matrix.every(Number.isFinite))
          throw Error('Effect anchor '+pose+' '+slot+' '+d.id);
        stats[visible?'registered':'hidden']++;
      }
    }
  }
  return stats;
}"""


def run(url):
    OUT.mkdir(exist_ok=True, parents=True)
    with sync_playwright() as pw:
        browser = pw.chromium.launch(headless=True, executable_path=os.getenv("CHROMIUM"),
                                     args=["--disable-accelerated-2d-canvas"])
        ctx = browser.new_context(viewport={"width":1440,"height":900}, reduced_motion="reduce")
        errors = []

        def open_tab():
            tab = ctx.new_page()
            tab.on("pageerror", lambda e: errors.append(str(e)))
            tab.goto(url+"#gear/rest-left")
            tab.wait_for_function("ready&&editingGear")
            return tab

        a, b = open_tab(), open_tab()
        a.evaluate("choosePiece('middle');selectDesign('beholder')")
        a.select_option("#relicMode","original")
        b.wait_for_function("gear.style('left','middle')==='beholder'&&relics.mode('beholder')==='original'")
        for tab in [a,b]:
            tab.keyboard.press("g")
            assert not tab.evaluate("gear.active()")
            tab.keyboard.press("g")
        b.evaluate("choosePiece('cuff');selectDesign('dragons')")
        b.select_option("#relicMode","motion")
        a.wait_for_function("relics.mode('dragons')==='motion'")
        a.reload()
        a.wait_for_function("ready&&editingGear")
        assert a.evaluate("relics.modes()") == {"beholder":"original","dragons":"motion"}
        b.close()
        a.evaluate("choosePiece('robe')")
        a.click("#browseGear")
        a.click('[data-grade-filter="gothic"]')
        assert a.locator("#collectionGrid button").count() == 10
        a.click('[data-grade-filter="all"]')
        a.fill("#collectionSearch","gothic")
        assert a.locator("#collectionGrid button").count() == 10
        a.click('[data-design="vest136"]')
        a.select_option("#relicMode","glow")
        a.locator("#robeGlow").fill("28")
        assert a.evaluate("relics.level('vest136') === .28 && relics.level('vest142') === .45")
        a.keyboard.press("g")
        assert not a.evaluate("gear.active()")
        a.screenshot(path=OUT/"paired.png")
        with a.expect_download() as download:
            a.click("#export")
        outfit=json.loads(download.value.path().read_bytes())["equipment"]
        assert outfit["robeGlow"] == {"vest136": .28}
        assert outfit["relicModes"] == {"beholder":"original","dragons":"motion","vest136":"glow"}
        assert a.evaluate("relics.paused()")
        a.click("#relicPause")
        assert a.evaluate("!relics.paused()")
        a.click("#relicPause")
        print(a.evaluate(CHECK))
        assert not errors, errors
        browser.close()


if __name__=="__main__":
    run(sys.argv[1] if len(sys.argv)>1 else (OUT.parent/"Atelier.html").as_uri())
