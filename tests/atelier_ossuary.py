"""Verify the fitted skulls in an isolated Atelier tab, including extreme rolls."""
from pathlib import Path
import os
import sys
from playwright.sync_api import sync_playwright


REGISTRATION = """() => {
  const identity=[1,0,0,1,0,0], cloth=gear.cloth('rest-left','ossuary').image;
  const {width:w,height:h}=cloth;
  const frame=cloth.getContext('2d').getImageData(0,0,w,h);
  const {mid,radius}=sleeveProfile(frame,false);
  const ctx=surface(w,h).getContext('2d',{willReadFrequently:true});
  // Both orbital centres in the original rib carving. Compare the projected
  // position to the actual lit sprite, including the shear at the lower ribs.
  const eyes=[[344,364,45],[350,360,141],[350,361,208],
              [352,363,288],[354,367,374],[358,371,466]];
  if(ossuary.running())throw Error('Reduced motion did not pause the robe');
  if(ossuary.advance(1))throw Error('Paused skulls changed');
  ossuary.toggle();
  for(let roll=-60;roll<=60;roll++){
    const matrices=ossuary.transforms(identity,roll),turn=sleeveTurn(roll);
    const inverse=sleeveInverse(turn.project);
    let prev=-1;
    for(let i=1;i<2000;i++){
      const u=i/1000-1,p=turn.project(u),slope=(p-prev)*1000;
      if(slope<.3||slope>2||Math.abs(inverse(p)-u)>.00001)
        throw Error('Fold at '+[roll,u,p,slope]);
      prev=p;
    }
    if(turn.project(.15)-turn.project(-.15)<.3*.819)throw Error('Crushed skull '+roll);
    ctx.clearRect(0,0,w,h);
    for(const [i,t] of ossuary.tracks.entries()){
      const tile=ossuary.frames[t[24+4*i]];
      ctx.save();
      ctx.transform(...matrices[i]);
      ctx.drawImage(tile,0,0,1,1);
      ctx.restore();
    }
    const ink=ctx.getImageData(0,0,w,h).data;
    for(const [l,r,y] of eyes){
      for(const x of [l,r]){
        const u=(x-mid[y])/radius[y];
        const cx=Math.round(mid[y]+radius[y]*turn.project(u));
        const p=4*(y*w+cx);
        if(ink[p+2]<135||ink[p+3]<100)throw Error('Lost orbit '+[x,y,roll]);
      }
    }
    for(let i=3;i<ink.length;i+=4)
      if(ink[i]>35&&frame.data[i]<128)throw Error('Outside cloth at '+roll);
  }
  // Sample exactly one loop. The gap below the front teeth must change
  // independently of the eyes. No part of the drawing moves before the call.
  function sample(t){
    ossuary.advance(t);
    ctx.clearRect(0,0,w,h);
    ossuary.draw(ctx,'rest-left',identity,0);
    return ctx.getImageData(354,72,1,1).data[3];
  }
  if(sample(0)!==0||sample(1)<200||sample(21)!==0)throw Error('Missing jaw or skipped loop');
  ossuary.toggle();
}"""


def run(url):
    with sync_playwright() as pw:
        browser = pw.chromium.launch(headless=True, executable_path=os.getenv("CHROMIUM"),
                                     args=["--disable-accelerated-2d-canvas"])
        page = browser.new_page(reduced_motion="reduce")
        errors = []
        page.on("pageerror", lambda exc: errors.append(str(exc)))
        page.goto(url + "?robe=ossuary#gear/ward_seal-left")
        page.wait_for_function("ready && editingGear && gear.robe()==='ossuary'")
        page.evaluate(REGISTRATION)
        toggle = page.locator("#vigilToggle")
        assert toggle.inner_text() == "Animate skulls"
        if page.evaluate("gear.active()"):
            page.keyboard.press("g")
        for mode in ("native", "retro"):
            if mode == "retro":
                page.keyboard.press("v")
            page.evaluate("window.beforeSkulls=$('tracePad').toDataURL()")
            toggle.click()
            assert toggle.inner_text() == "Pause skulls"
            page.wait_for_function("$('tracePad').toDataURL()!==beforeSkulls", timeout=8000)
            toggle.click()
            assert page.evaluate("!ossuary.running() && !vigil.running()")
            paused = page.evaluate("$('tracePad').toDataURL()")
            page.wait_for_timeout(240)
            assert paused == page.evaluate("$('tracePad').toDataURL()")
        page.select_option("#robeStyle", "vest119")
        assert toggle.inner_text() == "Animate eyes"
        toggle.click()
        page.select_option("#robeStyle", "ossuary")
        assert page.evaluate("!ossuary.running() && vigil.running()")
        page.select_option("#robeStyle", "orrery")
        assert not toggle.is_visible()
        assert not errors, errors
        browser.close()
        print("Ossuary passed. Six pairs of orbits at 121 rolls, jaw, loop, pause, Retro and wardrobe switch.")


if __name__ == "__main__":
    build = Path(__file__).resolve().parents[1] / "proof/hand_axes/Atelier.html"
    run(sys.argv[1] if len(sys.argv)>1 else build.as_uri())
