"""Check and photograph the new legendary designs using the packaged Atelier."""
import json
import os
from pathlib import Path
from playwright.sync_api import sync_playwright


OUT = Path(__file__).resolve().parents[1] / "proof/hand_axes"
# Expand only the gallery viewport for contact sheets. The tiles, labels and
# paintings come from the application's real Collection and lazy renderer.
GALLERY = """
#collection{max-width:none;max-height:none;width:1450px;height:auto;padding:21px}
#collection[data-sheet]{inset:auto;top:10px;left:25px;margin:0;height:fit-content}
#collection[data-sheet] .collectionTools,#dismissCollection{display:none}
#collectionGrid{grid-template-columns:repeat(5,1fr);overflow:visible}
#collectionGrid[data-type=rings]{grid-template-columns:repeat(6,1fr)}
#collectionGrid button{align-items:center;text-align:center;padding:11px 6px 14px}
#collectionGrid span{font-size:14px}
#collectionGrid canvas{height:172px}
#collectionGrid[data-type=robes] canvas{height:228px}
#collectionGrid[data-type=rings] canvas{height:137px}
"""


def run(browser):
    page = browser.new_page(viewport={"width":1520,"height":1480}, reduced_motion="reduce")
    errors = []
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.goto((OUT/"Atelier.html").as_uri()+"#gear/rest-left")
    page.wait_for_function("ready&&editingGear")
    page.add_style_tag(content=GALLERY)
    for slot,kind,count in [("middle","rings",30),("cuff","cuffs",15),("robe","robes",20)]:
        page.evaluate("s=>choosePiece(s)",slot)
        page.click("#browseGear")
        page.click('[data-grade-filter="new"]')
        page.wait_for_function("""()=>Array.from($('collectionGrid').querySelectorAll('canvas')).every(c=>
          c.getContext('2d').getImageData(0,0,c.width,c.height).data.some((v,i)=>i%4===3&&v>0))""")
        assert page.evaluate("""([kind,n])=>{
          const cells=[...$('collectionGrid').children],list=lootCatalog[kind];
          const paints=cells.map(b=>b.querySelector('canvas').toDataURL());
          return cells.length===n && new Set(paints).size===n && cells.every((b,i)=>{
            const d=list[list.length-n+i],base=designIndex.get(d.baseId);
            return b.dataset.design===d.id && d.rarity==='legendary' &&
              base.rarity==='base' && base.level<=d.level &&
              (kind==='robes'?isLegendaryRobe(d.id):!gear.setColors(d.id,{metal:'gold'}));
          })
        }""",[kind,count])
        page.evaluate("""kind=>{
          $('collection').dataset.sheet=kind;
          $('collectionTitle').textContent='The Hollow Choir    /    Legendary '+kind;
          $('collectionCount').textContent=$('collectionGrid').children.length+' new designs';
        }""",kind)
        page.mouse.move(0,0)
        page.locator("#collection").screenshot(path=OUT/f"legends-{kind}.png")
        page.evaluate("delete $('collection').dataset.sheet")
        page.locator("#collectionGrid button").first.click()
        assert page.evaluate("()=>matchesCollection(designIndex.get(currentDesign()),'new')")
        print(kind,count,"unique, selectable, fixed colors")
    page.evaluate("""()=>{
      const rings=['whitehart','crowncobra','deathcap','plaguebeak','swampking','deadroot'];
      for(const side of ['left','right']){
        for(const slot of ['index','middle','thumb'])gear.setStyle(side,slot,rings.shift());
        gear.setStyle(side,'cuff',side==='left'?'kraken':'scorchedabbey');
      }
      gear.setRobe('vest127');
      displayGear();
      gamePreview.show('ward-left');
    }""")
    profile=page.evaluate("previewData.profile")
    for mode in ("native","retro"):
        profile["video"]["retro"]=mode=="retro"
        page.set_input_files("#gameFile",dict(name="tuning.json",mimeType="application/json",
                                              buffer=json.dumps(profile).encode()))
        page.wait_for_function("""off=>{
          const label=$('gameStatus').textContent;
          return label.startsWith('File') && label.includes('Retro off')===off;
        }""",arg=mode=="native")
        page.evaluate("""()=>{
          $('gameSeek').value=28;
          $('gameSeek').dispatchEvent(new Event('input'));
          gamePreview.tick(0,true);
        }""")
        page.locator("#gameCanvas").screenshot(path=OUT/f"legends-{mode}.png")
    assert (OUT/"legends-native.png").read_bytes() != (OUT/"legends-retro.png").read_bytes()
    assert not errors, errors
    page.close()


if __name__=="__main__":
    with sync_playwright() as pw:
        browser=pw.chromium.launch(headless=True,executable_path=os.getenv("CHROMIUM"),
                                   args=["--enable-unsafe-swiftshader"])
        run(browser)
        browser.close()
