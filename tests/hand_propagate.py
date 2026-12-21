"""Propagate ring adjustments in isolated browser storage on the file or loopback build."""
import os
from pathlib import Path
import sys
from playwright.sync_api import sync_playwright


OUT = Path(__file__).resolve().parents[1] / "proof/hand_axes"
TARGET = sys.argv[1] if len(sys.argv)>1 else (OUT/"Atelier.html").as_uri()


def exercise(page):
    js, click = page.evaluate, page.click
    page.goto(TARGET+"#gear/rest-left")
    page.wait_for_function("ready&&editingGear")
    click('[data-piece="cuff"]')
    assert page.is_hidden("#propagateOpen")
    click('[data-piece="middle"]')
    click("#propagateOpen")
    assert page.is_disabled("#mirrorApply")
    click("#mirrorCancel")
    js("""()=>{
        gear.setRobe('raven');
        gear.setStyle('left','middle','domani');
        model.setCuffPair('rest-left','raven','cuff',-1);
        model.setGear('rest-left','middle@domani',{fit:{...gearDefaults,dx:6,dy:-3,scale:.98,roll:12,angle:-5,tilt:9}});
        model.setGear('rest-left','middle@ashband',{fit:{...gearDefaults,dx:2,angle:10},note:'Keep'});
        model.setGear('push-left','middle@domani',{fit:{...gearDefaults,dy:-4}});
        displayGear();
    }""")
    before = js("exportReview()")
    click("#propagateOpen")
    assert js("propagationPlan('rings').length===1039&&propagationPlan('ring').length===12")
    assert js("propagationPlan('finger').length===79")
    assert not page.is_checked("#mirrorOverwrite")
    assert "2 protected" in page.inner_text("#mirrorSummary")
    page.select_option("#propagatePose","clasp-left")
    click('[data-source="clasp-left/middle@ashband"]')
    assert "Clasp" in page.inner_text("#mirrorTargetLabel")
    page.screenshot(path=OUT/"game/propagate.png")
    click("#ringDetail")
    assert js("exportReview()")==before
    click("#mirrorApply")
    assert js("model.lastFitAction()==='propagate' && model.mirrorDepth()===1")
    assert "propagation" in page.inner_text("#mirrorUndo").lower()
    count = js("""()=>{
      let count=0;
      const check=(a,b)=>{if(Math.abs(a-b)>1e-5)throw Error(a+' versus '+b)};
      const offsets=(u,v)=>{
        const x=(v.x-u.x)/u.radius,y=(v.y-u.y)/u.radius,t=u.angle*deg;
        return [x*Math.cos(t)+y*Math.sin(t),y*Math.cos(t)-x*Math.sin(t)];
      };
      const a=fitting('rest-left','middle',true),A=fitting('rest-left','middle');
      const [x,y]=offsets(a,A);
      for(const id of ids){
        const b=fitting(id,'middle',true);
        for(const {id:ring} of lootCatalog.rings){
          const fit=model.getGear(id,'middle@'+ring).fit;
          if(!liveIds.includes(id)||id.endsWith('-right')||b.hidden){
            if(fit)throw Error('Out of scope '+id);
            continue;
          }
          if(id==='rest-left'&&ring==='ashband'){check(fit.dx,2);continue}
          if(id==='push-left'&&ring==='domani'){check(fit.dy,-4);continue}
          if(id==='rest-left'&&ring==='domani')continue;
          if(!fit)throw Error('Missing '+id+ring);
          const B=fitting(id,'middle',false,fit);
          const [u,v]=offsets(b,B);
          check(x,u);check(y,v);check(B.radius/b.radius,.98);
          check(B.angle-b.angle,-5);check(B.roll-b.roll,12);check(B.tilt-b.tilt,9);
          count++;
        }
      }
      return count;
    }""")
    after = js("exportReview()")
    assert count>500 and after["equipment"]["styles"]==before["equipment"]["styles"]
    for row in after["drawings"]:
        assert all(key.startswith("middle@") for key in row["gear"])
    assert "_mirrorUndo" not in after
    page.reload()
    page.wait_for_function("ready&&editingGear")
    assert js("exportReview()")==after
    click("#mirrorUndo")
    assert js("exportReview()")==before
    click('[data-piece="middle"]')
    click("#propagateOpen")
    click('[data-propagate="finger"]')
    click("#mirrorOverwrite")
    page.once("dialog",lambda d:d.dismiss())
    click("#mirrorApply")
    assert not page.is_checked("#mirrorOverwrite")
    assert js("exportReview()")==before
    click("#mirrorApply")
    assert js("!model.getGear('clasp-left','middle@ashband').fit&&model.getGear('rest-left','middle@ashband').fit.dx===2")
    click("#mirrorOpen")
    click("#mirrorApply")
    assert js("model.lastFitAction()==='mirror'&&model.mirrorDepth()===2")
    click("#mirrorUndo")
    assert js("model.lastFitAction()==='propagate'")
    page.keyboard.press("Control+z")
    assert js("exportReview()")==before
    js("""()=>{
        selectDrawing('rest-right');choosePiece('thumb');saveFit({...gearDefaults,angle:13,roll:14,dy:7});
        model.setGear('clasp-right','thumb',{fit:{...gearDefaults,dy:-2}});
        model.setDrawing('push-right',{axes:{thumb:{from:[100,320],to:[165,356]},index:null,middle:null}});
    }""")
    click("#propagateOpen")
    click('[data-propagate="ring"]')
    assert "Saved fit" in page.inner_text("#mirrorList") and "Traced axis" in page.inner_text("#mirrorList")
    click("#mirrorApply")
    assert js("""!model.getGear('push-right','thumb@domani').fit &&
                 !model.getGear('clasp-right','thumb@domani').fit &&
                 !model.getGear('channel-right','thumb@ashband').fit &&
                 model.getGear('channel-right','thumb@domani').fit.roll===14""")
    print("Verified",count,"new fits, protected edits, hidden fingers, three scopes, mixed undo and reload.")


if __name__=="__main__":
    with sync_playwright() as pw:
        browser=pw.chromium.launch(headless=True,executable_path=os.getenv("CHROMIUM"),
                                   args=["--enable-unsafe-swiftshader"])
        page=browser.new_page(viewport={"width":1440,"height":900},reduced_motion="reduce")
        errors=[]
        page.on("pageerror",lambda e: errors.append(str(e)))
        exercise(page)
        assert not errors,errors
        browser.close()
