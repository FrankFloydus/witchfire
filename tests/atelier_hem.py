"""Verify the painted rims and projected cloth limits in packaged Hand Atelier."""
import os
from pathlib import Path
import sys

from playwright.sync_api import sync_playwright


ROOT = Path(__file__).resolve().parents[1]
CHECK = """() => {
  const results = {};
  const robes = new Map(lootRobes.map(r => [r.id, r]));
  const bases = lootRobes.filter(r => r.rarity === 'base');
  if (robes.size !== 154 || new Set(robeNames).size !== robes.size ||
      bases.length !== 124 || lootRobes.filter(r => r.rarity === 'legendary').length !== 30)
    throw Error('Expected 124 unique base robes and thirty legends');
  for (const {id, level, rarity, baseId} of lootRobes) {
    const parent = robes.get(baseId);
    if (!Number.isInteger(level) || level < 1 || level > 100 ||
        parent?.rarity !== 'base' || parent.level > level ||
        (id === baseId) !== (rarity === 'base')) throw Error('Invalid robe progression '+id);
  }
  // Use only small gallery images here. A dye change must affect every base,
  // including the two original colors, while the legends keep their paint.
  const swatch = id => {
    const tile = gear.thumbnail(id);
    return tile.getContext('2d').getImageData(0,0,tile.width,tile.height).data;
  };
  const before = new Map(robeNames.map(id => [id, swatch(id)]));
  const previous = gear.dye();
  gear.setDye('#1baa85', 'painted');
  for (const id of robeNames) {
    const initial = before.get(id);
    const changed = swatch(id).some((channel,i) => channel !== initial[i]);
    if (changed !== (robes.get(id).rarity === 'base')) throw Error('Incorrect dye on '+id);
  }
  gear.setDye(previous.color, previous.mode, previous.custom);
  before.clear();
  // Use the exact aperture and placement order in painting.js. Wrists
  // extends 148 reference pixels below the usual game and grid framing.
  const bottom = 704 + 148;
  for (const style of robeNames) {
    const poses = Object.fromEntries(ids.map(id => [id, gear.cloth(id, style, true)]));
    // Scale along the cut, independent of screen rotation or wrist reflection.
    // Reproject the anchor from the original texture to catch pivot drift.
    for (const id of ids) {
      const f = fitting(id,style);
      const A = new DOMMatrix(poses[id].matrix);
      const B = new DOMMatrix(gear.cloth(id,style,true,{...f,scaleX:.86,scaleY:1.14}).matrix);
      // The first two robes have diagonal paintings. Measure two 100 px
      // vectors along the wrist axes rather than the PNG columns.
      const local = new DOMMatrix().translate(f.x,f.y).rotate(f.angle+90);
      const delta = local.inverse().multiply(B).multiply(A.inverse()).multiply(local);
      for (const [x,y] of [[0,0],[100,0],[0,100]]) {
        const q=delta.transformPoint({x,y});
        if (Math.hypot(q.x-.86*x,q.y-1.14*y)>.001)
          throw Error('Axis or wrist moved '+id+' / '+style);
      }
    }
    const bounds = {};
    for (const side of ['left', 'right']) {
      const {image} = gear.cloth('rest-' + side, style);
      const {width:w, height:h} = image;
      for (const id of ids.filter(key => key.endsWith('-'+side))) {
        const info = poses[id], rendered = gear.cloth(id, style);
        if (info.image || info.width !== w || info.height !== h ||
            rendered.image !== image || info.matrix.length !== 6 ||
            info.matrix.some((value, i) => value !== rendered.matrix[i] || !Number.isFinite(value)))
          throw Error('Inconsistent cloth export or uncached diagnostic '+id+' / '+style);
      }
      const p = image.getContext('2d').getImageData(0,0,w,h).data;
      if (vestmentCells.has(style)) {
        // A sheet may have an extra painting in a row. Its two narrow necks
        // can pass the perimeter checks while leaving the actual wrist bare.
        const id = 'rest-'+side;
        const f = fitting(id,style);
        const wrist = new DOMMatrix(poses[id].matrix).inverse()
          .translate(f.x,f.y).rotate(f.angle+90).scale(f.radius);
        for (const y of [.45,.85]) for (let x=-.74;x<.75;x+=.02) {
          const pt = wrist.transformPoint({x,y});
          if (!(p[(Math.floor(pt.y)*w+Math.floor(pt.x))*4+3]>90))
            throw Error('Open wrist under '+style+' '+side);
        }
      }
      let light = 0, l = w, r = -1, flap = w;
      for (let y=0; y<h; y++) {
        const row = y*w*4;
        if (p[row+3] > 4 || p[row+w*4-1] > 4) throw Error(style+' side cut at '+y);
        for (let i=row; i<row+w*2; i+=4) {
          if (p[i+3] < 128) continue;
          if (style==='ragged') {
            // The old crop at x=12 truncated the first fold inside the tile.
            if (y===175) flap = (i-row)/4;
            if (y===205 && (i-row)/4>flap-16) throw Error('Cropped violet point');
          }
          if (side==='left' ? p[i+1]>p[i]+16 : p[i+2]>p[i+1]+16 && p[i]>p[i+1]+10) light++;
          break;
        }
      }
      for (let x=0; x<w; x++) {
        if (p[4*((h-1)*w+x)+3] <= 4) continue;
        l = Math.min(l,x);
        r = Math.max(r,x);
      }
      if (light < h*.06 || r<=l) throw Error(style+' '+side+' missing rim or lower folds');
      bounds[side] = [l,r,h-1];
    }
    let minimum = Infinity;
    for (const clip of clips) for (const [i,frame] of clip.frames.entries()) {
      for (const hand of frame.hands) {
        const id = hand.pose+'-'+hand.side;
        const [scale,lx,ly,rx,ry] = registration[hand.pose];
        const right = hand.side==='right';
        const m = new DOMMatrix(hand.matrix).scale(scale)
          .rotate((hand.bones.Palm||0)*180/Math.PI)
          .translate(right ? rx-drawingSizes[id][0] : -lx, right ? -ry : -ly)
          .multiply(new DOMMatrix(poses[id].matrix));
        // The lowest painted row projects to a straight line. Its most
        // exposed point on either side must remain below the viewport.
        const [l,r,y] = bounds[hand.side];
        const gap = Math.min(m.b*l,m.b*r)+m.d*y+m.f-bottom;
        if (!(gap>0)) throw Error(style+' clipped on '+clip.id+' #'+(i+1));
        minimum = Math.min(minimum,gap);
      }
    }
    results[style] = Math.floor(minimum);
  }
  return results;
}"""


def run():
    page_name = "Atelier-preview.html" if "--preview" in sys.argv else "Atelier.html"
    with sync_playwright() as pw:
        browser = pw.chromium.launch(headless=True, executable_path=os.getenv("CHROMIUM"),
                                     args=["--disable-accelerated-2d-canvas"])
        page = browser.new_page(reduced_motion="reduce")
        page.goto((ROOT / "proof/hand_axes" / page_name).as_uri())
        page.wait_for_function("ready")
        results = page.evaluate(CHECK)
        closest = min(results, key=results.get)
        print(f"{len(results)} sleeves passed both sides. Smallest clearance in Wrists framing "
              f"{results[closest]} px ({closest}).")
        browser.close()


if __name__ == "__main__":
    run()
