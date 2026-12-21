"""Exercise Game / Drawings in a disposable browser and compare native wrist placement."""
import json
import os
from pathlib import Path
import sys
from playwright.sync_api import sync_playwright

OUT = Path(__file__).resolve().parents[1] / "proof/hand_axes"
TARGET = sys.argv[1] if len(sys.argv)>1 else (OUT/"Atelier.html").as_uri()


def compare(page):
    # Observe the actual CTM where the artist's gear is drawn in PNG coordinates.
    # Measure the four corners, not only the wrist, to catch rotation/scale errors.
    result = page.evaluate("""expected=>{
      const surface=document.createElement('canvas');
      surface.width=1920;surface.height=1080;
      const draw=gear.draw;
      const profile={height:49,angle:-1,spacing:68,enabled:true};
      let worst=0,count=0,transforms;
      try{
        gear.draw=(ctx,id)=>{
          const actual=ctx.getTransform(),ref=new DOMMatrix(transforms.shift());
          const [width,height]=drawingSizes[id];
          for(const x of [0,width])for(const y of [0,height]){
            const a=actual.transformPoint({x,y}),b=ref.transformPoint({x,y});
            const error=Math.hypot(a.x-b.x,a.y-b.y);
            if(error>.01)throw Error(id+' #'+count+' error '+error+' px');
            worst=Math.max(worst,error);
          }
          count++;
        };
        for(const c of previewData.clips){
          for(let i=0;i<c.frames.length;i++){
            transforms=expected[c.id][i];
            art.paint(surface,c,i,{pov:true,raw:true,game:profile});
            if(transforms.length)throw Error('Missing wrist '+c.id);
          }
        }
      }finally{gear.draw=draw}
      return {count,worst};
    }""",json.loads((OUT/"game-wrists.json").read_bytes()))
    assert result["count"]==5528
    print("Compared",result["count"],"wrist transforms. Maximum corner error",result["worst"],"px.",flush=True)


def exercise(page):
    js=page.evaluate
    page.wait_for_function("ready && view==='game' && $('gameFrame').textContent")
    assert page.locator("#gameList button").count()==20
    assert page.locator('[data-clip="cast-left"] small').inner_text()=="Left"
    assert page.locator('[data-clip="ward-right"] small').inner_text()=="Right"
    if TARGET.startswith("http") or os.getenv("ATELIER_LIVE"):
        page.wait_for_function("$('gameStatus').textContent.startsWith('Godot')")
    page.screenshot(path=OUT/"game/web-preview.png")
    page.click('[data-clip="ward-right"]')
    page.press("body","End")
    # The seek bar reflects the rendered frame on the next animation tick.
    page.wait_for_function("$('gameSeek').value===$('gameSeek').max")
    page.press("body","ArrowLeft")
    page.wait_for_function("+$('gameSeek').value===+$('gameSeek').max-1")
    page.click("#gameDrawing")
    assert js("view==='drawings'&&drawingId.endsWith('-right')&&$('drawingPovClip').value==='ward-right'")
    page.click("#drawingPovOpen")
    assert js("view==='game'&&+$('gameSeek').value===+$('gameSeek').max-1")
    page.click("#gameFull")
    page.wait_for_function("document.fullscreenElement||$('gameView').classList.contains('focus')")
    page.click("#gameFull")
    page.click('[data-clip="idle-both"]')
    page.click("#gamePlay")
    page.wait_for_function("+$('gameSeek').value>0")
    page.click("#gamePlay")
    page.set_input_files("#gameFile",dict(name="tuning.json",mimeType="application/json",
        buffer=json.dumps(dict(version=1,hands=dict(height=70,angle=12,spacing=33),
            video=dict(retro=False,pixels=3,levels=11,dither=.51))).encode()))
    page.wait_for_function("$('gameStatus').textContent.includes('Height 70')")
    assert "Retro off" in page.inner_text("#gameStatus")
    page.click("#gameSync")
    page.wait_for_function("!$('gameStatus').textContent.startsWith('File')")
    if TARGET.startswith("http") or os.getenv("ATELIER_LIVE"):
        page.wait_for_function("$('gameStatus').textContent.startsWith('Godot')")
    page.click("#gameDrawing")
    page.click("#gearTab")
    js("()=>selectDrawing('rest-right')")
    page.select_option("#drawingPovClip","ward-left")
    page.click("#drawingPovOpen")
    page.click("#gameDrawing")
    assert js("drawingId==='rest-right'&&$('drawingPovClip').value==='ward-left'")
    page.select_option("#drawingPovClip","idle-both")
    js("()=>{selectDrawing('rest-left');choosePiece('middle');selectDesign('domani')}")
    page.wait_for_function("$('drawingPovClip').value==='idle-both'")
    page.screenshot(path=OUT/"game/web-small.png")
    def move(n):
        js("n=>{const el=$('fit-dx');el.value=n;el.dispatchEvent(new Event('input'))}",n)
    for slot,selector,dest in (("middle","#ringStyle","ashband"),("cuff","#cuffStyle","hide"),
                               ("robe","#robeStyle","vest1")):
        js("s=>choosePiece(s)",slot)
        move(17)
        if slot=="robe":
            page.click("#cuffBelow")
        page.click("#copyPosition")
        page.select_option(selector,dest)
        page.click("#pastePosition")
        assert js("combinedFit(drawingId,piece).dx===17")
    assert js("cuffLayer('rest-left','vest1')===-1&&cuffLayer('rest-right','vest1')===1")
    page.click("#allPoses")
    page.click("#cuffBelow")
    page.click("#poseFit")
    page.click("#cuffAbove")
    assert js("cuffLayer('rest-left','vest1')===1&&cuffLayer('rest-right','vest1')===-1")
    # Pair defaults outrank even a drawing-specific robe setting.
    page.click("#allPoses")
    page.click("#pairBelow")
    assert js("cuffLayer('rest-left','vest1')===-1 && cuffLayer('rest-left','ragged')===-1")
    page.click("#poseFit")
    assert js("$('pairAuto').ariaPressed==='true' && $('cuffLayerHint').textContent.includes('All poses')")
    page.click("#pairAbove")
    assert js("cuffLayer('rest-left','vest1')===1 && cuffLayer('clasp-left','vest1')===-1")
    page.screenshot(path=OUT/"game/web-tools.png")
    page.reload()
    page.wait_for_function("ready && view==='drawings' && editingGear")
    assert js("cuffLayer('rest-left','vest1')===1&&cuffLayer('rest-right','vest1')===-1")
    assert js("combinedFit('rest-left','middle').dx===17&&combinedFit('rest-left','cuff').dx===17")
    page.click('[data-piece="cuff"]')
    assert js("$('pairAbove').ariaPressed==='true'")
    page.select_option("#cuffStyle","cuff")
    assert js("$('pairAuto').ariaPressed==='true' && cuffLayer('rest-left','vest1')===1")
    page.select_option("#cuffStyle","hide")
    page.click("#pairAuto")
    assert js("cuffLayer('rest-left','vest1')===-1")
    page.click("#allPoses")
    page.click("#pairAuto")
    assert js("cuffLayer('rest-left','vest1')===1 && !model.exportData().modelCuffPairs")
    assert js("model.exportData().drawings.every(row=>!row.cuffPairs)")
    for drawing in js("liveIds"):
        js("id=>selectDrawing(id)",drawing)
        page.wait_for_function("""()=>{
          const c=previewData.clips.find(t=>t.id===$('drawingPovClip').value);
          return c.frames[+$('gameSeek').value]?.hands.some(h=>sourceId(h)===drawingId);
        }""")
    page.click("#drawingPovOpen")
    page.click("#bookMode")
    assert js("view==='flip' && !$('book').hidden")
    print("20 clips, 26 drawing links, both scopes, all types, file sync and persistence passed.",flush=True)


if __name__=="__main__":
    with sync_playwright() as pw:
        browser=pw.chromium.launch(headless=True,executable_path=os.getenv("CHROMIUM"),
                                     args=["--enable-unsafe-swiftshader"])
        page=browser.new_page(viewport={"width":1440,"height":900},reduced_motion="reduce")
        errors=[]
        page.on("pageerror",lambda e: errors.append(str(e)))
        page.on("console",lambda m: errors.append(m.text) if "Atelier WebGL" in m.text else None)
        page.goto(TARGET+"#game/idle-both")
        exercise(page)
        compare(page)
        assert not errors,errors
        browser.close()
