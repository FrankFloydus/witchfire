"""Run in an isolated browser. With GODOT set, compare the actual Forward+ post pass."""
import base64
import os
from pathlib import Path
import subprocess
import sys
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "proof/hand_axes/retro"
GODOT = os.getenv("GODOT")
TARGET = sys.argv[1] if len(sys.argv)>1 else (OUT.parent/"Atelier.html").as_uri()


def reference(page):
    # Both renderers must receive the very same, unprocessed RGBA hand layer.
    png = page.evaluate("""()=>{
      const frame={hands:[]};
      for(const side of ['left','right']){
        const c=clips.find(c=>c.id==='undertow-'+side);
        const palms=c.frames.filter(f=>f.hands[0].pose==='turn_palm');
        frame.hands.push(palms[Math.floor(palms.length/2)].hands[0]);
      }
      const target=surface(1280,720);
      art.paint(target,{id:'proof',side:'both',frames:[frame]},0,{pov:true,raw:true});
      return target.toDataURL().split(',')[1];
    }""")
    (OUT/"undertow-preview.png").write_bytes(base64.b64decode(png))
    subprocess.run([GODOT,"--minimized","--quit-after","140","--resolution","280x180",
                    "--path",str(ROOT),"--audio-driver","Dummy","--fixed-fps","60",
                    "--script","res://tests/atelier_retro.gd","--","--test-no-mouse-capture"],
                   cwd=ROOT, timeout=70, check=True)


def compare(page, software):
    def data(name):
        return "data:image/png;base64,"+base64.b64encode((OUT/name).read_bytes()).decode()

    for name in ("Native","Game","Fine","Classic","Coarse","Defaults"):
        diff, mae, png=page.evaluate("""async ([name,base,ref])=>{
          const load=async src=>{const img=new Image();img.src=src;await img.decode();return img};
          const probe=surface(1280,720),ctx=probe.getContext('2d',{willReadFrequently:true});
          const get=()=>ctx.getImageData(0,0,1280,720).data;
          ctx.drawImage(await load(ref),0,0);
          const expected=get();
          ctx.clearRect(0,0,1280,720);
          ctx.drawImage(await load(base),0,0);
          const saved={...retro};
          Object.assign(retro,name==='Game'?{pixels:3,levels:14,dither:.49}:retroConfig.presets[name]??retroConfig.defaults);
          retro.enabled=name!=='Native';
          if(retro.enabled)retroRenderer.apply(probe);
          else{ctx.globalCompositeOperation='destination-over';ctx.fillStyle='#292630';ctx.fillRect(0,0,1280,720)}
          Object.assign(retro,saved);
          const actual=get();
          let diff=0,total=0;
          for(let i=0;i<actual.length;i+=4){
            let max=0;
            for(let c=0;c<3;c++){
              const d=Math.abs(actual[i+c]-expected[i+c]);
              total+=d;max=Math.max(max,d);
            }
            if(max>1)diff++;
          }
          return [diff,total/(1280*720*3),probe.toDataURL().split(',')[1]];
        }""",[name,data("undertow-preview.png"),data("godot-"+name+".png")])
        mode="cpu" if software else "web"
        (OUT/f"{mode}-{name}.png").write_bytes(base64.b64decode(png))
        print(f"{mode} / {name}  {diff} of 921600 pixels differ by >1  MAE {mae:.5f}")
        assert diff<9216 and mae<.12, name


def exercise(page):
    js=page.evaluate
    click=page.click
    key=page.keyboard.press
    def settle():
        js("()=>new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(()=>done())))")
    assert js("!retro.enabled && view==='grid'")
    original=js("cards[0].canvas.toDataURL()")
    click("#gallery [data-toggle-retro]")
    settle()
    assert js("retro.enabled") and js("cards[0].canvas.toDataURL()")!=original
    click("#pauseGrid")
    page.wait_for_function("gridPlaying && wall>.18 && cards[0].last>0")
    assert js("retro.enabled")
    click("#pauseGrid")
    click("[data-id=undertow-left] .plate")
    click("#play")
    key("v")
    page.wait_for_function("playing && !retro.enabled && frame>0")
    key("v")
    assert js("playing && retro.enabled")
    js("seek(6)")
    # Older files may still contain frame annotations. Playback must keep
    # their data intact without exposing editing or voting controls.
    js("model.set('undertow-left',6,{note:'Legacy frame'})")
    assert page.locator("#notes,#toggleNotes,[data-vote]").count()==0
    assert js("retro.enabled && frame===6 && !playing")
    key("Tab")
    click("#book [data-retro-settings]")
    for name in ("Fine","Classic","Coarse"):
        click(f"[data-preset={name}]")
        assert js("n=>Object.entries(retroConfig.presets[n]).every(([k,v])=>v===retro[k])",name)
    click("#retroDefaults")
    assert js("retro.pixels===2 && retro.levels===20 && retro.dither===.24")
    page.focus("#retroPixels")
    key("ArrowRight")
    assert js("retro.pixels===3 && frame===6")
    page.focus("#retroLevels")
    key("ArrowLeft")
    assert js("retro.levels===19 && frame===6")
    page.focus("#retroDither")
    key("ArrowRight")
    assert js("retro.dither===.25 && frame===6")
    click("#retroGame")
    page.wait_for_function("!$('retroGame').disabled")
    assert js("retroConfig.game ? Object.entries(retroConfig.game).every(([k,v])=>retro[k]===v) : retro.levels===19")
    settle()
    page.screenshot(path=OUT/"controls.png")
    click("#retroPov")
    page.select_option("#retroWidth","1280")
    assert js("pov && retro.width===1280 && frame===6")
    key("Escape")
    assert js("$('retroPanel').hidden && view==='flip'")
    settle()
    camera=js("large.toDataURL()")
    key("v")
    settle()
    assert js("!retro.enabled && frame===6") and js("large.toDataURL()")!=camera
    key("v")
    settle()
    assert js("large.toDataURL()")==camera
    key("f")
    page.wait_for_function("view==='full'")
    click("#book [data-retro-settings]")
    page.select_option("#retroWidth","1920")
    click("#retroClose")
    settle()
    assert js("retro.width===1920 && frame===6 && retro.enabled")
    page.screenshot(path=OUT/"fullscreen.png")
    key("f")
    page.wait_for_function("view==='flip'")
    click("#drawingsMode")
    click("#library [data-retro-settings]")
    click("[data-preset=Classic]")
    click("#retroClose")
    key("g")
    settle()
    assert js("view==='drawings' && gear.active() && retro.enabled")
    image=js("$('tracePad').toDataURL()")
    key("v")
    settle()
    assert js("$('tracePad').toDataURL()")!=image
    key("v")
    settle()
    assert js("retro.enabled && retro.levels===10")
    page.reload()
    page.wait_for_function("ready")
    assert js("retro.enabled && retro.levels===10 && retro.width===1920")
    assert js("model.get('undertow-left',6).note")== "Legacy frame"
    if not js("retroConfig.live"):
        click("[data-retro-settings]:visible")
        page.set_input_files("#retroFile",{"name":"tuning.json","mimeType":"application/json",
            "buffer":b'{"version":1,"video":{"pixels":4,"levels":13,"dither":0.55}}'})
        page.wait_for_function("retro.pixels===4 && retro.levels===13 && retro.dither===.55")
    print("Grid, flipbook, 16:9, fullscreen, drawings, gear, saved preferences and legacy data preservation passed.")


if __name__=="__main__":
    OUT.mkdir(parents=True,exist_ok=True)
    with sync_playwright() as pw:
        for software in ([False,True] if GODOT else [False]):
            browser=pw.chromium.launch(headless=True,executable_path=os.getenv("CHROMIUM"),
                                       args=["--disable-webgl"] if software else [])
            page=browser.new_page(viewport={"width":1560,"height":920},reduced_motion="reduce")
            failures=[]
            page.on("pageerror",lambda e: failures.append(str(e)))
            page.on("console",lambda m: failures.append(m.text) if "Atelier WebGL" in m.text else None)
            page.set_default_timeout(12000)
            page.goto(TARGET)
            page.wait_for_function("ready")
            if GODOT:
                if not software:
                    reference(page)
                compare(page,software)
            if not software:
                exercise(page)
            assert not failures,failures
            browser.close()
