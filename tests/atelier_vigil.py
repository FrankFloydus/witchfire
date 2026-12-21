"""Exercise the actual fitted sleeve, including the independent paused gaze."""
from pathlib import Path
import os
import sys
from playwright.sync_api import sync_playwright


def run(url):
    with sync_playwright() as pw:
        browser = pw.chromium.launch(headless=True, executable_path=os.getenv("CHROMIUM"),
                                     args=["--disable-accelerated-2d-canvas"])
        page = browser.new_page(reduced_motion="no-preference")
        failures = []
        page.on("pageerror", lambda exc: failures.append(str(exc)))
        page.goto(url + "?robe=vest119#gear/rest-left")
        page.wait_for_function("ready && view==='drawings'")
        toggle = page.locator("#vigilToggle")
        assert toggle.inner_text() == "Pause eyes"
        toggle.click()
        assert page.evaluate("!vigil.running() && gear.robe()===vigil.robe")
        sample = """async () => {
          const p=$('tracePad'), start=p.toDataURL();
          for(let i=0;i<20;i++){
            await new Promise(r=>setTimeout(r,80));
            if(start!==p.toDataURL())return true;
          }
          return false;
        }"""
        assert not page.evaluate(sample)
        toggle.click()
        assert page.evaluate(sample)
        toggle.click()
        page.keyboard.press("v")
        toggle.click()
        assert page.evaluate(sample)
        toggle.click()
        # The same source-space silhouette is reflected on the other wrist.
        # Test all possible shared + local integer roll combinations.
        outside = page.evaluate("""() => {
          const im=gear.cloth('rest-left',vigil.robe).image,w=im.width,h=im.height;
          const source=im.getContext('2d').getImageData(0,0,w,h).data;
          const c=surface(w,h).getContext('2d',{willReadFrequently:true});
          const leaks=[];
          for(let r=-60;r<=60;r++){
            c.resetTransform();c.clearRect(0,0,w,h);
            vigil.draw(c,'rest-left',[1,0,0,1,0,0],r);
            const eyes=c.getImageData(0,0,w,h).data;
            for(let i=3;i<source.length;i+=4)if(eyes[i]>48 && source[i]<128){
              leaks.push([r,(i>>2)%w,Math.floor((i>>2)/w)]);break;
            }
          }
          return leaks;
        }""")
        assert not outside, outside
        page.locator("#robeStyle").select_option("vest118")
        assert not toggle.is_visible()
        assert not failures, failures
        browser.close()
        print("The Adder's Vigil passed motion, pause, Retro, 121 sleeve rolls and wardrobe change.")


if __name__ == "__main__":
    build = Path(__file__).resolve().parents[1]/"proof/hand_axes/Atelier.html"
    run(sys.argv[1] if len(sys.argv)>1 else build.as_uri())
