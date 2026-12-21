"""Audit original and custom sleeve colours in a fresh, isolated Hand Atelier."""
import base64
import os
import sys
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "proof/robe_bases"
CHECK = """() => {
  const bases = lootRobes.filter(r => r.rarity === 'base');
  const pages = [];
  if (bases.length !== 124) throw Error('Base count');
  const signatures = new Set(), collars = new Set();
  function signature(tile) {
    const p = tile.getContext('2d').getImageData(0,0,tile.width,88).data;
    let h = 0, contour = 0;
    for(let i=0;i<p.length;i++){
      h = (Math.imul(h,31)+p[i])|0;
      if(i%4===3)contour=(Math.imul(contour,31)+(p[i]>127))|0;
    }
    return [h,contour];
  }
  for(let i=0;i<bases.length;i++){
    const {id,name} = bases[i];
    gear.setRobe(id);
    const original = gear.thumbnail(id);
    const [paint,contour] = signature(original);
    signatures.add(paint);
    collars.add(contour);
    if(!/^#[a-f0-9]{6}$/i.test(robePigment(id))) throw Error('Bad thread '+id);
    for(const mode of ['painted','multiply','original']){
      gear.setDye('#9340bd',mode,true);
      if((signature(gear.thumbnail(id))[0]===paint)!==(mode==='original'))
        throw Error('Bad dye '+mode+' '+id);
    }
    gear.setDye('#9340bd','painted',false);
    if(signature(gear.thumbnail(id))[0]!==paint)throw Error('Legacy fallback '+id);
    if(i===0||i===7||(i>7&&(i-7)%45===0)){
      const n = Math.min(i===0?7:45,bases.length-i);
      const canvas = surface(9*175,Math.ceil(n/9)*186);
      const c = canvas.getContext('2d');
      c.fillStyle='#151419';
      c.fillRect(0,0,canvas.width,canvas.height);
      c.font='14px Georgia'; c.textAlign='center';
      pages.push({canvas,c,first:i});
    }
    const {c,first} = pages.at(-1), col=(i-first)%9, row=Math.floor((i-first)/9);
    const x=175*col, y=186*row;
    c.fillStyle=col%2 ? '#232028':'#1d1b21';
    c.fillRect(x+2,y+2,171,182);
    c.drawImage(original,x+5,y+6,165,148);
    c.fillStyle='#eedac2';
    c.fillText(name,x+87,y+174,165);
  }
  if(signatures.size!==bases.length||collars.size!==bases.length)
    throw Error('Duplicate upper paint or silhouette: '+[signatures.size,collars.size]);
  // Composite the real hand underneath the front edge. Align to the local
  // wrist frame so small gaps remain visible across the entire catalog.
  const wrists=[];
  for(const [i,{id,name}] of bases.entries()){
    if(i===0||i===7||(i>7&&(i-7)%45===0)){
      const n=Math.min(i===0?7:45,bases.length-i);
      const canvas=surface(9*184,Math.ceil(n/9)*166);
      const c=canvas.getContext('2d');
      c.fillStyle='#151419';
      c.fillRect(0,0,canvas.width,canvas.height);
      c.font='14px Georgia'; c.textAlign='center';
      wrists.push({canvas,c,first:i});
    }
    const pose='rest-left', f=fitting(pose,id);
    const {c,first}=wrists.at(-1),x=((i-first)%9)*184,y=Math.floor((i-first)/9)*166;
    const cloth=gear.cloth(pose,id);
    c.save();
    c.fillStyle='#29262e';
    c.fillRect(x+1,y+1,182,142);
    c.beginPath();c.rect(x+1,y+1,182,142);c.clip();
    c.translate(x+92,y+50);
    c.scale(46/f.radius,46/f.radius);
    c.rotate(-(f.angle+90)*deg);
    c.translate(-f.x,-f.y);
    c.drawImage(art.source(pose),0,0);
    c.transform(...cloth.matrix);
    c.drawImage(cloth.image,0,0);
    c.restore();
    c.fillStyle='#eedac2';
    c.fillText(name,x+92,y+159,177);
  }
  pages.push(...wrists);
  return pages.map(p=>p.canvas.toDataURL().split(',')[1]);
}"""

if __name__ == "__main__":
    OUT.mkdir(exist_ok=True, parents=True)
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path=os.getenv("CHROMIUM"),
                                     args=["--disable-accelerated-2d-canvas"])
        page = browser.new_page(reduced_motion="reduce")
        target = "Atelier-preview.html" if "--preview" in sys.argv else "Atelier.html"
        page.goto((ROOT / "proof/hand_axes" / target).as_uri())
        page.wait_for_function("ready")
        for i, data in enumerate(page.evaluate(CHECK)):
            prefix = "catalog" if i < 4 else "worn"
            (OUT / f"{prefix}-{i % 4}.png").write_bytes(base64.b64decode(data))
        browser.close()
    print("124 base wrists, native, painted violet, multiply and legacy reset passed.")
