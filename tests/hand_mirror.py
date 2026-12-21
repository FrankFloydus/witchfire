"""Verify Gear Mirror in a disposable browser. Never load a personal Chrome profile."""
import os
import sys
from pathlib import Path
from playwright.sync_api import sync_playwright


OUT = Path(__file__).resolve().parents[1] / "proof/hand_axes"
TARGET = sys.argv[1] if len(sys.argv) > 1 else (OUT / "Atelier.html").as_uri()


def geometry(page):
    # Compare in the two bone frames, independent of global PNG orientation.
    counts = page.evaluate("""() => {
      let visible=0,hidden=0;
      const check=(a,b)=>{if(!Number.isFinite(a-b)||Math.abs(a-b)>1e-5)throw Error(a+' versus '+b)};
      function offsets(base,pos){
        const x=(pos.x-base.x)/base.radius,y=(pos.y-base.y)/base.radius;
        const t=base.angle*deg;
        return [x*Math.cos(t)+y*Math.sin(t),y*Math.cos(t)-x*Math.sin(t)];
      }
      const common={...gearDefaults,dx:1,dy:3,angle:5,roll:-2,scale:1.04};
      for(const src of ids)for(const slot of [...slotNames,'ragged','raven']){
        const dst=oppositeDrawing(src),cloth=robeNames.includes(slot);
        const a=fitting(src,slot,true),b=fitting(dst,slot,true);
        const design=designFor(src,slot),key=reviewKey(src,slot);
        const local={dx:13,dy:-4,roll:11,angle:-7,scale:1.12,tilt:cloth?0:4};
        const shared=cloth?{...common,scaleX:.8,scaleY:1.16}:common;
        if(cloth)Object.assign(local,{scaleX:1.25,scaleY:.83});
        model.setModelFit(design,shared);
        model.setGear(src,key,{fit:local});
        const entry=mirrorEntry(src,slot);
        if(a.hidden||b.hidden){
          if(entry.skip!=='Occluded')throw Error('Missing occlusion');
          hidden++;
        }else{
          if(entry.skip||entry.protectedBy!=='Shared fit')throw Error('Unexpected shared status for '+src+' '+slot);
          const A=fitting(src,slot),B=fitting(dst,slot,false,composeFit(entry.fit,shared));
          const [u,v]=offsets(a,A),[U,V]=offsets(b,B);
          check(u,U);check(v,-V);
          check(A.angle-a.angle,b.angle-B.angle);
          check(A.radius/a.radius,B.radius/b.radius);
          check(A.roll-a.roll,(cloth?1:-1)*(B.roll-b.roll));
          if(cloth){
            // Width cancels out across scopes. The local value is still 125%.
            check(A.scaleX,1);check(A.scaleY,1.16*.83);
            check(A.scaleX,B.scaleX);check(A.scaleY,B.scaleY);
            check(entry.fit.scaleX,local.scaleX);check(entry.fit.scaleY,local.scaleY);
          }else{
            check(A.tilt-a.tilt,B.tilt-b.tilt);
            if('scaleX' in entry.fit||'scaleY' in entry.fit)throw Error('Scaled jewelry');
          }
          visible++;
        }
        model.setModelFit(design,null);
        model.setGear(src,key,{fit:null});
      }
      return {visible,hidden};
    }""")
    assert counts["visible"] + counts["hidden"] == 180
    print("Geometry in both directions", counts, flush=True)


def exercise(page):
    js, click = page.evaluate, page.click
    page.goto(TARGET + "#gear/rest-left")
    page.wait_for_function("ready&&editingGear")
    geometry(page)
    js("""()=>{
      gear.setRobe('raven');
      gear.setStyle('right','index','ashband');
      model.setGear('rest-right','index@ashband',{fit:{...gearDefaults,dx:8}});
      model.setGear('rest-right','middle@domani',{fit:{...gearDefaults,dx:-3},note:'Keep',verdict:'accept'});
      model.setGear('rest-right','thumb',{fit:{...gearDefaults,scale:.98}});
      model.setCuffPair('rest-right','raven','cuff',-1);
      const change={...gearDefaults,dx:7,angle:-8,roll:12};
      for(const slot of [...slotNames,'raven'])model.setGear('rest-left',reviewKey('rest-left',slot),{fit:change});
      model.setGear('rest-left','raven',{fit:{...change,dx:30,scale:1.3}});
      for(const id of ['clasp-left','push-left'])model.setGear(id,'raven',{fit:change});
      displayGear();choosePiece('middle');
    }""")
    before = js("exportReview()")
    click("#mirrorOpen")
    assert page.is_disabled("#mirrorApply")
    assert not page.is_checked("#mirrorOverwrite")
    click('[data-mirror="pose"]')
    assert page.locator('#mirrorList [data-status="keep"]').count() == 2
    assert page.locator('#mirrorList [data-status="ready"]').count() == 3
    assert js("exportReview()") == before
    page.screenshot(path=OUT / "game/mirror-saved.png")
    click("#mirrorApply")
    assert js("""()=>{
      const get=k=>model.getGear('rest-right',k).fit;
      return get('index@domani').roll===-12 && get('index@ashband').dx===8 &&
       gear.style('right','index')==='ashband' && get('middle@domani').dx===-3 &&
       get('raven').roll===12 && get('raven').scale===1.3 && get('raven').dx < -29 &&
       !get('thumb@domani') && cuffLayer('rest-right','raven')===-1
    }""")
    page.reload()
    page.wait_for_function("ready&&editingGear")
    click("#mirrorUndo")
    assert js("exportReview()") == before
    click('[data-piece="middle"]')
    click("#mirrorOpen")
    click("#mirrorOverwrite")
    page.once("dialog", lambda dialog: dialog.dismiss())
    click("#mirrorApply")
    assert not page.is_checked("#mirrorOverwrite")
    assert js("exportReview()") == before
    click("#mirrorOverwrite")
    page.once("dialog", lambda dialog: dialog.accept())
    click("#mirrorApply")
    assert js("model.getGear('rest-right','middle@domani').fit.roll===-12")
    page.keyboard.press("Control+z")
    assert js("exportReview()") == before
    click('[data-piece="robe"]')
    click("#mirrorOpen")
    click('[data-mirror="all"]')
    click('[data-source="clasp-left"]')
    assert page.locator('#mirrorList [data-status="ready"]').count() == 3
    click("#mirrorApply")
    assert js("model.mirrorDepth()===1")
    js("model.setGear('clasp-right','raven',{fit:{...gearDefaults,dy:17}})")
    click("#mirrorUndo")
    assert js("""model.getGear('clasp-right','raven').fit.dy===17 &&
              !model.getGear('push-right','raven').fit && !model.getGear('rest-right','raven').fit""")
    js("""()=>{
      model.setDrawing('push-left',{axes:{middle:null,index:null,thumb:{from:[403,356],to:[458,320]}}});
      selectDrawing('push-right');choosePiece('thumb');
      saveFit({...gearDefaults,dy:5});
    }""")
    click("#mirrorOpen")
    assert page.is_disabled("#mirrorApply") and "Traced axis" in page.inner_text("#mirrorList")
    page.keyboard.press("Escape")
    assert js("view==='drawings'&&drawingId==='push-right'")
    print("Piece, entire pose, all poses, protection, overwrite, reload, Ctrl+Z and manual edits passed.")


def dimensions(page):
    js, click = page.evaluate, page.click

    def adjust(field, value):
        page.locator("#fit-" + field).evaluate("""(el,value)=>{
          el.value=value;el.dispatchEvent(new Event('input'));
        }""", value)

    js("()=>{selectDrawing('rest-left');choosePiece('shroud')}")
    cuff = js("fitting(drawingId,'cuff')")
    for axis in ("scaleX", "scaleY"):
        slider = page.locator("#fit-" + axis)
        assert slider.is_visible() and slider.is_enabled()
        assert slider.evaluate("el=>[+el.min,+el.max,+el.step,+el.value]") == [.6, 1.5, .01, 1]
        assert page.inner_text("#value-" + axis) == "100%"
        slider.hover()
        assert page.is_visible("#hint-" + axis)
    click("#worn")
    assert page.is_disabled("#fit-scaleX") and page.is_disabled("#fit-scaleY")
    click("#worn")
    adjust("scale", 1.1)
    adjust("scaleX", 1.2)
    adjust("scaleY", .9)
    click("#allPoses")
    adjust("scaleX", .8)
    adjust("scaleY", 1.1)
    assert js("fitting(drawingId,'cuff')") == cuff
    click("#poseFit")
    assert page.inner_text("#value-scale") == "110%"
    assert page.inner_text("#value-scaleX") == "120%"
    assert page.inner_text("#value-scaleY") == "90%"
    click("#copyPosition")
    js("model.setModelFit('pelt',{...gearDefaults,scaleX:.8,scaleY:.9})")
    page.select_option("#robeStyle", "pelt")
    click("#pastePosition")
    assert js("""()=>{
      const f=currentPiece().fit,t=fitting(drawingId,piece);
      return f.scale===1.1&&Math.abs(f.scaleX-1.2)<1e-6&&Math.abs(f.scaleY-1.1)<1e-6&&
        Math.abs(t.scaleX-.96)<1e-6&&Math.abs(t.scaleY-.99)<1e-6;
    }""")
    # Preview the new shape only after opting in to overwrite the other wrist.
    js("model.setGear('rest-right','pelt',{fit:{...gearDefaults,scaleX:.75}})")
    click("#mirrorOpen")
    assert page.is_disabled("#mirrorApply")
    initial = js("$('mirrorTarget').toDataURL()")
    click("#mirrorOverwrite")
    assert js("$('mirrorTarget').toDataURL()") != initial
    assert js("model.getGear('rest-right','pelt').fit.scaleX===.75")
    page.once("dialog", lambda dialog: dialog.accept())
    click("#mirrorApply")
    assert js("""()=>{
      const f=model.getGear('rest-right','pelt').fit;
      return f.scaleX===1.2&&f.scaleY===1.1&&f.scale===1.1;
    }""")
    click("#mirrorUndo")
    assert js("model.getGear('rest-right','pelt').fit.scaleX===.75")
    click("#resetFit")
    assert js("!currentPiece().fit&&fitting(drawingId,piece).scaleX===.8")
    click("#allPoses")
    click("#copyPosition")
    page.select_option("#robeStyle", "moth")
    click("#pastePosition")
    assert js("model.getModelFit('moth').scaleX===.8&&model.getModelFit('moth').scaleY===.9")
    click("#resetFit")
    click("#poseFit")
    adjust("scaleX", 1.4)
    adjust("scaleX", 1)
    assert js("!('scaleX' in currentPiece().fit)&&!('scaleY' in currentPiece().fit)")
    # A missing axis means 100%, even when the target has a width override.
    assert js("""()=>{
      model.setGear('rest-right','moth',{fit:{...gearDefaults,scaleY:1.25}});
      const row=mirrorEntry('rest-left','moth');
      return !row.skip&&row.protectedBy==='Saved fit'&&!('scaleY' in row.fit);
    }""")
    for slot in ("index", "cuff"):
        click(f'[data-piece="{slot}"]')
        assert page.is_hidden("#fit-scaleX") and page.is_hidden("#fit-scaleY")
        before = js("currentPiece().fit")
        adjust("scaleY", 1.3)
        assert js("currentPiece().fit") == before
    print("Independent sleeve width and length, clipboard, Mirror and protected edits passed.")


if __name__ == "__main__":
    with sync_playwright() as pw:
        browser = pw.chromium.launch(headless=True, executable_path=os.getenv("CHROMIUM"),
                                     args=["--enable-unsafe-swiftshader"])
        page = browser.new_page(viewport={"width":1440,"height":900}, reduced_motion="reduce")
        errors = []
        page.on("pageerror", lambda e: errors.append(str(e)))
        exercise(page)
        dimensions(page)
        assert not errors, errors
        browser.close()
