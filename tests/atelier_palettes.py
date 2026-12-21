"""Exercise custom finishes and swatches in an isolated Atelier browser profile."""
import json
import os
from pathlib import Path
import sys

from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
READY = "ready && editingGear && drawingId==='rest-left'"
METAL, GEM, CLOTH = "#aa5500", "#442288", "#6cb991"

# Render just the selected design. A changed input alone cannot prove the art updated.
PAINT = """() => {
  if(isRobe()) return gear.thumbnail(piece).toDataURL();
  const tile = surface(1254,1254);
  gear.renderSlot(tile.getContext('2d'),drawingId,piece);
  const f = fitting(drawingId,piece);
  const crop = surface(220,220);
  crop.getContext('2d').drawImage(tile,110-Math.round(f.x),110-Math.round(f.y));
  return crop.toDataURL();
}"""


def exercise(page):
    js = page.evaluate
    page.wait_for_function(READY)
    # Start with a pre-palette outfit including a hidden ring and a named finish.
    js("""() => {
      const old = gear.outfit();
      delete old.palettes;
      old.robe = 'vest65';
      old.styles.left.thumb = 'band';
      old.worn.right.index = false;
      old.finishes.domani = {metal:'brass',gem:'ruby'};
      localStorage.setItem(outfitKey,JSON.stringify(old));
    }""")
    page.reload()
    page.wait_for_function(READY)
    js("choosePiece('index')")
    assert js("gear.palettes()") == []
    assert page.input_value("#metalColor") == "brass"
    assert page.input_value("#gemColor") == "ruby"

    def name_palette(button, name):
        page.click(button)
        page.fill("#paletteName", name)
        page.click("#savePalette")
        assert page.input_value("#paletteSelect") == name

    def apply(color):
        page.click(f'#paletteColors [data-color="{color}"]')

    def check_color(channel, picker, color):
        assert page.input_value(picker) == color
        assert page.input_value(f"#{channel}Hex").lower().lstrip("#") == color[1:]
        if channel == "dye":
            assert js("gear.dye().color") == color
        else:
            assert page.input_value("#paletteTarget") == channel
            assert page.input_value(f"#{channel}Color") == "custom"
            assert js("key=>gear.colors('domani')[key]", channel) == color

    name_palette("#newPalette", "Workshop")
    name_palette("#renamePalette", "Autumn")
    page.click("#newPalette")
    page.fill("#paletteName", "autumn")
    page.press("#paletteName", "Enter")
    assert page.is_visible("#paletteForm") and js("gear.palettes().length") == 1
    page.click("#cancelPalette")
    for channel, picker, color, alternate in (
        ("metal", "#metalPicker", METAL, "#143985"),
        ("gem", "#gemPicker", GEM, "#c8a327"),
        ("dye", "#dyeColor", CLOTH, "#be3852"),
    ):
        if channel == "dye":
            js("choosePiece('robe')")
            assert js("piece") == "vest65" and page.is_hidden("#paletteTarget")
            page.select_option("#dyeMode", "multiply")
        before = js(PAINT)
        field = page.locator(f"#{channel}Hex")
        field.fill(color.upper() if channel != "gem" else color[1:])
        field.press("Enter" if channel != "gem" else "Tab")
        check_color(channel, picker, color)
        field.fill("nothex")
        field.press("Enter")
        check_color(channel, picker, color)
        painted = js(PAINT)
        assert painted != before, channel
        page.click("#addColor")
        assert page.is_disabled("#addColor")
        page.fill(picker, alternate)
        check_color(channel, picker, alternate)
        assert js(PAINT) != painted, channel
        apply(color)
        check_color(channel, picker, color)
        assert js(PAINT) == painted, channel

    autumn = {"name": "Autumn", "colors": [METAL, GEM, CLOTH]}
    assert js("gear.palettes()") == [autumn]
    assert not js("gear.setPalettes([{name:'Rejected',colors:['#gggggg']}])")
    assert js("gear.palettes()") == [autumn]
    page.click("#removeColor")
    assert js("gear.palettes()[0].colors") == [METAL, GEM]
    assert js("gear.dye().color") == CLOTH
    page.click("#addColor")
    name_palette("#newPalette", "Embers")
    ember = "#bd2707"
    page.fill("#dyeColor", ember)
    page.click("#addColor")
    page.select_option("#paletteSelect", "Autumn")
    apply(CLOTH)
    assert js("gear.dye()") == {"color": CLOTH, "mode": "multiply", "custom": True}

    # Swatches work across materials. Legendary colours stay fixed.
    js("choosePiece('cuff')")
    page.select_option("#paletteTarget", "metal")
    apply(CLOTH)
    assert js("gear.colors('cuff').metal") == CLOTH
    js("choosePiece('thumb')")
    assert page.is_hidden("#paletteTarget") and page.is_hidden("#gemHex")
    page.select_option("#ringStyle", "beholder")
    assert page.is_hidden("#palettePanel") and page.is_visible("#legendPalette")
    assert not js("gear.setColors('beholder',{gem:'#123456'})")
    page.select_option("#ringStyle", "band")
    js("choosePiece('index')")
    page.select_option("#metalColor", "gold")
    assert js("gear.colors('domani')") == {"metal": "gold", "gem": GEM}
    page.select_option("#paletteTarget", "metal")
    apply(METAL)

    saved = js("gear.outfit()")
    assert saved["palettes"] == [autumn, {"name": "Embers", "colors": [ember]}]
    assert saved["finishes"]["domani"] == {"metal": METAL, "gem": GEM}
    assert saved["styles"]["left"]["thumb"] == "band" and not saved["worn"]["right"]["index"]
    page.reload()
    page.wait_for_function(READY)
    assert js("gear.outfit()") == saved
    page.select_option("#paletteSelect", "Autumn")
    assert page.locator("#paletteColors [data-color]").count() == 3
    with page.expect_download() as download:
        page.click("#export")
    payload = download.value.path().read_bytes()
    equipment = json.loads(payload)["equipment"]
    for key in ("palettes", "finishes", "clothDyes", "styles", "worn", "robe"):
        assert equipment[key] == saved[key], key

    page.once("dialog", lambda dialog: dialog.accept())
    page.click("#deletePalette")
    assert js("gear.palettes()") == saved["palettes"][1:]
    assert js("gear.colors('domani').metal") == METAL
    # The incoming name wins case-insensitively, other local palettes survive.
    local = {"name": "Local", "colors": ["#124375"]}
    prior = [local, {"name": "EMBERS", "colors": ["#224488"]}]
    assert js("rows=>gear.setPalettes(rows)", prior)
    js("gear.setColors('domani',{metal:'#123456',gem:'#654321'}); displayGear()")
    assert js("gear.colors('domani')") == {"metal": "#123456", "gem": "#654321"}
    upload = {"name": "palettes.json", "mimeType": "application/json", "buffer": payload}
    page.set_input_files("#importFile", upload)
    page.click("#modalCancel")
    assert js("gear.palettes()") == prior
    page.set_input_files("#importFile", upload)
    page.click("#modalOk")
    page.wait_for_function("$('toast').textContent==='Atelier settings imported'")
    merged = dict(saved, palettes=saved["palettes"] + [local])
    assert js("gear.outfit()") == merged
    js("() => { const old = gear.outfit(); delete old.palettes; gear.restore(old) }")
    assert js("gear.outfit()") == merged


def run(url):
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path=os.getenv("CHROMIUM"),
                                     args=["--disable-accelerated-2d-canvas"])
        page = browser.new_page(viewport={"width": 1440, "height": 900}, reduced_motion="reduce")
        errors = []
        page.on("pageerror", lambda exc: errors.append(str(exc)))
        page.goto(url + "#gear/rest-left")
        exercise(page)
        assert not errors, errors
        browser.close()
    print("HEX, pickers, named palettes, legacy gear, reload and JSON round trip passed.")


if __name__ == "__main__":
    target = "Atelier-preview.html" if "--preview" in sys.argv else "Atelier.html"
    run(next((arg for arg in sys.argv[1:] if not arg.startswith("--")),
             (ROOT / "proof/hand_axes" / target).as_uri()))
