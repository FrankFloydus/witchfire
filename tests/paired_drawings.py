"""Exercise the paired Drawings workspace with real mouse input and isolated storage."""
import math
import os
from pathlib import Path
import sys

from playwright.sync_api import sync_playwright


def check(page):
    js, click, mouse = page.evaluate, page.click, page.mouse
    page.wait_for_function("ready && view==='drawings' && editingGear")
    box = page.locator("#tracePad").bounding_box()
    w, h = box["width"], box["height"]
    unit = min(w / 2508, h / 1254)
    cx, cy = box["x"] + w / 2, box["y"] + h / 2

    def point(side, x, y):
        return cx + (x - (1254 if side == "left" else 0)) * unit, cy + (y - 627) * unit

    def drag(start, end):
        mouse.move(*start)
        mouse.down()
        mouse.move(*end, steps=4)
        mouse.up()

    # At fit, the middle of either palm should be opaque. Check the actual
    # backing store at high DPI independently of the editor's projection.
    for side in ("left", "right"):
        x, y = point(side, 565 if side == "left" else 689, 708)
        assert js("""([x,y])=>{
            const pad=$('tracePad'),r=pad.getBoundingClientRect();
            return pad.getContext('2d').getImageData((x-r.x)*pad.width/r.width,
                (y-r.y)*pad.height/r.height,1,1).data[3]>240;
        }""", [x, y])
        mouse.click(x, y)
        assert page.input_value("#drawing") == "rest-" + side
        assert page.get_attribute(f"[data-hand-select={side}]", "aria-pressed") == "true"

    click("[data-hand-select=left]")
    click("#allPoses")
    x, y = js("()=>{const f=fitting('rest-right','index');return [f.x,f.y]}")
    drag(point("right", x, y), point("right", x + 36, y - 22))
    assert js("drawingId==='rest-right' && piece==='index' && !fitModel")
    assert js("!model.getGear('rest-left','index@domani').fit && !model.getModelFit('domani')")
    fit = js("currentPiece().fit")
    assert abs(fit["dx"] - 36) <= 1 and abs(fit["dy"] + 22) <= 1
    assert js("location.hash==='#gear/rest-right' && $('mirrorOpen').textContent==='Mirror to left'")

    click("#mirrorOpen")
    click("#mirrorApply")
    assert js("model.getGear('rest-left','index@domani').fit.dx===-currentPiece().fit.dx")
    page.keyboard.press("Control+z")
    assert not js("model.getGear('rest-left','index@domani').fit")
    click("#propagateOpen")
    click("[data-propagate=finger]")
    click("#mirrorApply")
    assert js("!!model.getGear('rest-right','index@band').fit && !model.getGear('rest-left','index@band').fit")
    click("#mirrorUndo")
    assert not js("model.getGear('rest-right','index@band').fit")

    # Change hands in the middle of a zoomed session without losing the camera.
    origin = js("tracing.project('rest-left',[0,0])")
    click("#zoomOut")
    assert page.inner_text("#fitDrawing") == "80%"
    before = js("tracing.project('rest-left',[0,0])")
    page.keyboard.down("Space")
    drag((cx, cy), (cx + 37, cy - 15))
    page.keyboard.up("Space")
    click("[data-hand-select=left]")
    after = js("tracing.project('rest-left',[0,0])")
    assert math.dist(after, [before[0]+37, before[1]-15]) < 1
    mouse.move(cx, cy)
    mouse.wheel(0, 130)
    page.wait_for_function("parseInt($('fitDrawing').textContent)<80")
    for _ in range(12):
        if page.is_disabled("#zoomOut"):
            break
        click("#zoomOut")
    assert page.inner_text("#fitDrawing") == "10%" and page.is_disabled("#zoomOut")
    click("#fitDrawing")
    assert math.dist(js("tracing.project('rest-left',[0,0])"), origin) < .01

    click("#artTab")
    click("[data-finger=thumb]")
    drag(point("right", 616, 795), point("right", 456, 704))
    assert js("drawingId==='rest-right' && !model.getDrawing('rest-left').axes.thumb")
    line = js("currentArt().axes.thumb")
    assert math.dist(line["from"], [616, 795]) < 1 and math.dist(line["to"], [456, 704]) < 1
    click("[data-finger=index]")
    drag(point("left", 634, 598), point("left", 790, 489))
    assert js("drawingId==='rest-left' && !!currentArt().axes.index")
    page.keyboard.press("Control+z")
    assert js("!currentArt().axes.index && !!model.getDrawing('rest-right').axes.thumb")
    page.keyboard.press("Control+z")
    assert js("drawingId==='rest-right' && !currentArt().axes.thumb")
    # A click on a visible cuff selects it even in Drawing. Dragging on gear
    # instead must keep the original Drawing gesture and create an axis.
    x, y = js("()=>{const f=fitting('rest-left','cuff');return [f.x,f.y]}")
    mouse.click(*point("left", x, y))
    assert js("editingGear && drawingId==='rest-left' && piece==='cuff' && !currentPiece().fit")
    click("#artTab")
    drag(point("left", x, y), point("left", x+60, y-60))
    assert js("!editingGear && !!currentArt().axes.thumb")
    page.keyboard.press("Control+z")
    page.keyboard.press("r")
    mouse.click(*point("right", 1060, 1100))
    assert js("editingGear && drawingId==='rest-right' && piece==='ragged' && !currentPiece().fit")
    page.keyboard.press("v")
    assert js("retro.enabled")
    page.keyboard.press("v")
    assert js("!retro.enabled && model.getGear('rest-right','index@domani').fit") == fit


def run(url):
    with sync_playwright() as pw:
        browser = pw.chromium.launch(headless=True, executable_path=os.getenv("CHROMIUM"),
                                     args=["--disable-accelerated-2d-canvas"])
        page = browser.new_page(viewport={"width": 1440, "height": 900}, device_scale_factor=1.5,
                                reduced_motion="reduce")
        errors = []
        page.on("pageerror", lambda exc: errors.append(str(exc)))
        try:
            page.goto(url + "#gear/rest-left")
            check(page)
            assert not errors, errors
        finally:
            browser.close()
    print("Paired Drawings passed on both wrists, 10% zoom, pan, tracing, batch tools and Retro.")


if __name__ == "__main__":
    default = Path(__file__).resolve().parents[1] / "proof/hand_axes/Atelier.html"
    target = sys.argv[1] if len(sys.argv) > 1 else str(default)
    run(target if target.startswith(("http://127.0.0.1:", "http://localhost:")) else Path(target).resolve().as_uri())
