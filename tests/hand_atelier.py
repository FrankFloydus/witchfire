"""Verify Hand Atelier and backward-compatible JSON in an isolated browser context."""
import base64
import hashlib
import json
import math
import os
import sys
from pathlib import Path
from playwright.sync_api import sync_playwright


ROOT = Path(__file__).resolve().parents[1]


def check_single_charge(page):
    """The solo pair runs independently of the unmodified combined animation."""
    solo = page.evaluate("clips.filter(c=>c.id.startsWith('single-'))")
    assert [c["id"] for c in solo] == ["single-left", "single-right"]
    times = []
    for c in solo:
        side = c["side"]
        assert c["id"] == "single-" + side
        frames = c["frames"]
        assert all(len(f["hands"]) == 1 and f["hands"][0]["side"] == side for f in frames)
        poses = [f["hands"][0]["pose"] for f in frames]
        changes = [p for i,p in enumerate(poses) if i == 0 or poses[i-1] != p]
        assert changes == ["rest", "clasp", "channel", "push", "clasp", "rest"], changes
        marks = {f["marker"]: f for f in frames if f["marker"]}
        assert sum(f["marker"] == "Release" for f in frames) == 1
        assert marks["Charged"]["hands"][0]["pose"] == "channel"
        assert marks["Release"]["hands"][0]["pose"] == "push"
        assert marks["Charged"]["time"] < marks["Release"]["time"] < marks["Recover"]["time"]
        held = [f["hands"][0] for f in frames if f["hands"][0]["pose"] == "channel"
                and f["time"] >= marks["Charged"]["time"]]
        assert len({json.dumps(h["bones"], sort_keys=True) for h in held}) > 8
        assert len({tuple(h["matrix"]) for h in held}) > 8
        for f in frames:
            a,b,cx,d,x,y = f["hands"][0]["matrix"]
            assert a > 0 and abs(a-d) < .00001 and abs(b+cx) < .00001
            assert 0 < (x if side == "left" else 1280-x) < 640
        times.append([(f["time"],f["duration"],f["marker"]) for f in frames])
    assert times[0] == times[1]
    assert page.evaluate("clips.find(c=>c.id==='charge').side==='both'")
    return sum(map(len,times))


def check_invocation(page):
    """Lift an open hand on its own side, preserving the approved palm and aim."""
    pair = page.evaluate("clips.filter(c=>c.id.startsWith('invocation-'))")
    assert [c["id"] for c in pair] == ["invocation-left", "invocation-right"]
    timings = []
    for clip in pair:
        side, frames = clip["side"], clip["frames"]
        assert clip["id"] == "invocation-" + side
        assert all(len(f["hands"]) == 1 for f in frames)
        hands = [f["hands"][0] for f in frames]
        assert len(hands) == 55 and all(h["side"] == side for h in hands)
        joints = {"Index", "Middle", "Ring", "Little"}
        for n, hand in enumerate(hands, 1):
            assert set(hand["bones"]) == (joints if 22 <= n <= 39 else set()), (side, n)
        for digit, peak in zip(("Index", "Middle", "Ring", "Little"), (-.227, -.087, .035, .174)):
            curve = [h["bones"].get(digit, 0) for h in hands]
            if side == "right":
                curve = [-x for x in curve]
            assert max(abs(a-b) for a,b in zip(curve,curve[1:])) < .06, (side, digit)
            assert abs(max(curve, key=abs) - peak) < .003
            assert curve.index(max(curve, key=abs)) + 1 in (27, 28)
        poses = [h["pose"] for h in hands]
        changes = [p for i,p in enumerate(poses) if i == 0 or poses[i-1] != p]
        assert changes == ["rest", "turn_edge", "turn_palm", "turn_edge", "rest"], changes
        assert poses[:7] == ["rest"] * 5 + ["turn_edge"] * 2
        assert poses[45:] == ["turn_edge"] * 2 + ["rest"] * 8
        marks = {f["marker"]:i for i,f in enumerate(frames) if f["marker"]}
        assert [f["marker"] for f in frames if f["marker"]] == [
            "Turn", "Scoop", "Dip", "Invoke", "Lift", "Spread", "Recoil", "Recover"]
        assert poses[7:45] == ["turn_palm"] * 38
        assert marks["Dip"] == 12 and marks["Spread"] == 26
        heights = [h["matrix"][5] for h in hands]
        bottom = max(heights[marks["Dip"]:marks["Invoke"]])
        top = heights[marks["Spread"]]
        assert bottom - top >= 100, (side, bottom, top)
        for h in hands:
            a,b,c,d,x,_ = h["matrix"]
            assert a > 0 and abs(a-d) < .00001 and abs(b+c) < .00001
            assert 0 < (x if side == "left" else 1280-x) < 640
        timings.append([(f["time"], f["duration"], f["marker"]) for f in frames])
    assert timings[0] == timings[1]
    assert page.evaluate("""()=>{
      const target=surface(1280,720), ctx=target.getContext('2d',{willReadFrequently:true});
      const opaque=(x,y,w,h)=>ctx.getImageData(x,y,w,h).data.some((v,i)=>i%4===3 && v>=128);
      for(const c of clips.filter(c=>c.id.startsWith('invocation-'))){
        let lastTop;
        for(const i of c.frames.keys()){
          art.paint(target,c,i,{pov:true,raw:true});
          if(!opaque(0,719,1280,1) || opaque(626,346,28,28))
            throw Error('Detached forearm or obstructed aim in '+c.id+' #'+(i+1));
          // Measure the actual outline at both ends of the wrist roll.
          // Equal pivot heights alone can still produce a visible snap.
          if(i<8 || (i>=45 && i<50)){
            const x=c.side==='left'?0:640;
            const pixels=ctx.getImageData(x,0,640,720).data;
            const first=pixels.findIndex((value,k)=>k%4===3 && value>=128);
            const top=Math.floor(first/(640*4));
            if(first<0 || (i!==0 && i!==45 && Math.abs(top-lastTop)>14))
              throw Error('Wrist roll jump in '+c.id+' #'+(i+1)+' '+lastTop+' to '+top);
            lastTop=top;
          }
        }
      }
      return true;
    }""")
    return sum(map(len,timings))


def check_snap(page):
    """Check both Snap paintings in native pixels and their registration on screen."""
    pair = page.evaluate("clips.filter(c=>c.id.startsWith('snap-'))")
    assert [c["id"] for c in pair] == ["snap-left", "snap-right"]
    for clip in pair:
        frames = clip["frames"]
        assert len(frames) == 22 and round(frames[-1]["time"] + frames[-1]["duration"], 5) == .66
        assert [(i+1, f["marker"], f["time"]) for i,f in enumerate(frames) if f["marker"]] == [
            (4,"Press",.09), (9,"Tension",.245), (12,"Snap",.335), (14,"Recoil",.38), (18,"Recover",.5)]
        assert all(len(f["hands"]) == 1 for f in frames)
        h = [f["hands"][0] for f in frames]
        assert all(a["side"] == clip["side"] and a["bones"] == {} for a in h)
        assert [a["pose"] for a in h] == ["rest"]*3+["snap_press"]*8+["snap_strike"]*6+["rest"]*5
        assert h[0] == h[-1]
        # #11 and #12 almost coincide. #13 has intentional recoil, still at the same size.
        motion = []
        for hand in h[10:13]:
            a,b,c,d,x,y = hand["matrix"]
            assert a > 0 and abs(a-d) < .00001 and abs(b+c) < .00001, hand
            motion.append(((x,y), math.hypot(a,b), math.atan2(b,a)))
        for i, (travel, scale, turn) in enumerate(((2, .00001, .007), (18, .0021, .086))):
            p,s,r = motion[i]
            q,t,u = motion[i+1]
            assert math.dist(p,q) < travel and abs(s-t) < scale and abs(r-u) < turn, (clip["id"], motion)
    page.evaluate("""()=>{
      if(gear.active())throw Error('Expected bare preview');
      const canvas=surface(1280,720),ctx=canvas.getContext('2d',{willReadFrequently:true});
      for(const c of clips.filter(c=>c.id.startsWith('snap-'))){
        const anchors=[];
        for(const i of c.frames.keys()){
          art.paint(canvas,c,i,{pov:true,raw:true});
          const px=ctx.getImageData(0,0,1280,720).data;
          const opaque=(a,k)=>k%4===3 && a>127;
          const top=Math.floor(px.findIndex(opaque)/(1280*4));
          if(top<0 || !px.subarray(-1280*4).some(opaque))
            throw Error(c.id+' detached arm '+(i+1));
          anchors.push(top);
        }
        for(const i of [3,11,17]) if(Math.abs(anchors[i-1]-anchors[i])>14)
          throw Error(c.id+' index jump '+(i+1)+' '+anchors);
        // These are two complete paintings. Register the cuffs relative to
        // their wrists, then inspect each pressure and release silhouette.
        const right=c.side==='right', w=1254, top=190;
        const cuff=pose=>{
          const {from,to,radius}=fittings[pose+'-'+c.side].cuff;
          const [,x,y]=registration[pose];
          return [radius,...[from,to].flatMap(([u,v])=>[(right?w-u:u)-x,v-y])];
        };
        if(fittings['snap_press-'+c.side].middle.hidden || !fittings['snap_strike-'+c.side].middle.hidden ||
           String(cuff('snap_press'))!==String(cuff('snap_strike')))throw Error(c.id+' incorrect Snap fit');

        // Undo the wrist transform to compare the actual painter with each
        // original at native resolution. Include both nails and the wrist.
        const [held,released,recoil]=[10,11,12].map(i=>{
          const h=c.frames[i].hands[0], [unit,x,y]=registration[h.pose];
          if(fingertips[h.pose] || fingertips[h.pose+'-'+c.side])throw Error(c.id+' unexpected finger rig');
          const matrix=[1/unit,0,0,1/unit,right?w-x:x,y-16-top];
          art.paint(canvas,{...c,frames:[{hands:[{...h,matrix}]}]},0,{pov:true,raw:true});
          const stamp=skinSurface(art.source(sourceId(h)),h,false);
          const base=stamp.canvas.getContext('2d').getImageData(0,top,w,720);
          const native=new Uint32Array(base.data.buffer);
          const rendered=new Uint32Array(ctx.getImageData(0,0,w,720).data.buffer);
          for(let k=0;k<rendered.length;k++)if(rendered[k]!==native[k])
            throw Error(c.id+' #'+(i+1)+' changed the painting at '+k%w+','+(top+Math.floor(k/w)));
          return rendered;
        });
        if(recoil.some((p,i)=>p!==released[i]))throw Error(c.id+' repainted Strike during recoil');
        const pixel=(p,x,y)=>p[(y-top)*w+(right?w-1-x:x)];
        const solid=(p,x,y)=>pixel(p,x,y)>>>24>=128;
        for(const [p,tipX,tipY] of [[held,857,287],[released,875,304]]){
          // The pointing nail joins a single continuous index above the hook.
          if(!solid(p,tipX,tipY))throw Error(c.id+' missing index nail');
          for(let y=330;y<=390;y++){
            let runs=0;
            for(let x=550;x<940;x++)if(solid(p,x,y)&&!solid(p,x-1,y))runs++;
            if(runs!==1)throw Error(c.id+' split index at '+y);
          }
        }
        // The middle finger arches up in Press and drops behind the thumb in
        // Strike. Check its former position, the freed gap and the folded ridge.
        for(let x=751;x<=765;x++)for(let y=440;y<=456;y++)
          if(!solid(held,x,y) || solid(released,x,y))throw Error(c.id+' middle failed to release');
        for(let x=730;x<=789;x++)for(let y=465;y<=535;y++)
          if(solid(released,x,y))throw Error(c.id+' closed gap above middle');
        for(let x=668;x<=758;x++)for(let y=567;y<=615;y++)
          if(!solid(released,x,y))throw Error(c.id+' missing middle at '+x+','+y);
        const tone=y=>{
          let sum=0;
          for(let x=674;x<=711;x++)sum+=(pixel(released,x,y)>>>8)&255;
          return sum/38;
        };
        if(tone(569)-tone(606)<45)throw Error(c.id+' missing folded knuckle');
        for(let y=560;y<=602;y++)if(Math.min(tone(y-10),tone(y+10))-tone(y)>45)
          throw Error(c.id+' second knuckle at row '+y);

        // These two thumbnails are newly painted in perspective. Require
        // comparable coverage and an upward release, clear of the index.
        const nail=(p,x0,y0)=>{
          let area=0, sx=0, sy=0;
          for(let x=x0;x<x0+115;x++)for(let y=y0;y<y0+71;y++){
            const rgba=pixel(p,x,y),g=(rgba>>>8)&255,b=(rgba>>>16)&255;
            if((rgba>>>24)>127 && g<88 && b-g>16){area++;sx+=x;sy+=y}
          }
          return {area,x:sx/area,y:sy/area};
        };
        const before=nail(held,824,568), after=nail(released,778,526);
        if(before.area<3900 || after.area<3300 || after.area/before.area<.72 ||
            before.y-after.y<30 || before.x-after.x<20)
          throw Error(c.id+' thumb release '+JSON.stringify({before,after}));
      }
    }""")
    return sum(len(c["frames"]) for c in pair)


def check_ward(page):
    """Keep the sign intact from contact through the wrist snap."""
    pair = page.evaluate("clips.filter(c=>c.id.startsWith('ward-'))")
    assert [c["id"] for c in pair] == ["ward-left", "ward-right"]
    timings = []
    for c in pair:
        side, frames = c["side"], c["frames"]
        assert c["title"] == "Ward" and c["id"] == "ward-" + side
        assert all(len(f["hands"]) == 1 and f["hands"][0]["side"] == side for f in frames)
        h = [f["hands"][0] for f in frames]
        timings.append([(f["time"], f["duration"], f["marker"]) for f in frames])
        markers = {f["marker"]: i for i,f in enumerate(frames) if f["marker"]}
        assert list(markers) == ["Raise","Ward","Hold","Lower","Recover"]
        start, plant, hold, lower, recover = markers.values()
        assert (start, plant, hold, lower, recover, len(h)) == (3, 9, 13, 43, 52, 57)
        assert [p["pose"] for p in h] == (["rest"]*start + ["ward_seal"]*(recover-start) +
                                         ["rest"]*(len(h)-recover))
        idle = page.evaluate("s=>clips.find(c=>c.id==='idle-'+s).frames[0].hands[0].matrix", side)
        assert h[0] == h[-1] and h[0]["matrix"] == idle
        assert h[hold] == h[lower] and frames[lower]["time"]-frames[hold]["time"] >= .75
        assert h[plant]["matrix"][5] < idle[5]-60
        assert not h[plant]["bones"]
        assert all(p["matrix"] == h[plant]["matrix"] for p in h[plant:lower+1])
        for finger in ("Index","Middle","Thumb"):
            curve = [p["bones"].get(finger,0) for p in h[hold:lower]]
            assert max(curve)-min(curve) > .04, (side, finger)
        turns = [p["bones"].get("Palm",0)*(1 if side=="left" else -1) for p in h]
        assert not any(turns[:45] + turns[recover:])
        assert all(0 < b-a < .1 for a,b in zip(turns[44:recover-1], turns[45:recover]))
        assert .25 < turns[recover-1] < .32
        assert all(p["bones"].get("Index",0)==0 for p in h[45:recover])
        for finger in ("Middle","Thumb"):
            curve = [p["bones"].get(finger,0) for p in h[45:recover]]
            assert max(curve)-min(curve) > .075
        heights = [p["matrix"][5] for p in h]
        assert heights[:plant+1] == sorted(heights[:plant+1], reverse=True)
        # A short extension and decisive pull, followed by slower settling.
        assert max(heights[i+1]-heights[i] for i in range(lower,recover)) > 12
        for p in h:
            a,b,u,d,_,_ = p["matrix"]
            assert a > 0 and abs(a-d) < .00001 and abs(b+u) < .00001
        for a,b in zip(h,h[1:]):
            assert abs(a["matrix"][1]-b["matrix"][1]) < .08, (a,b)
    assert timings[0] == timings[1]
    # Check the real 16:9 silhouette on every frame. The wrist should leave
    # the bottom of the screen and neither hand should cross the sightline.
    page.evaluate("""()=>{
      const canvas=surface(1280,720), ctx=canvas.getContext('2d',{willReadFrequently:true});
      for (const clip of clips.filter(c=>c.id.startsWith('ward-'))){
        const left=clip.side==='left';
        const pose='ward_seal';
        const stamp=skinSurface(art.source(pose+'-'+clip.side),{pose,side:clip.side},false);
        const g=stamp.canvas.getContext('2d',{willReadFrequently:true});
        const [w,H]=drawingSizes[pose+'-'+clip.side], [unit,wx,wy]=registration[pose];
        const pixels=()=>new Uint32Array(g.getImageData(stamp.pad,stamp.pad,w,H).data.buffer);
        const base=pixels();
        const moving=new Set();
        for(const [i,f] of clip.frames.entries()){
          const hand=f.hands[0];
          if(hand.pose!==pose)continue;
          stamp.bend(hand.bones);
          const shown=pixels();
          for(let k=0;k<shown.length;k++)if(base[k]!==shown[k]){
            const x=left?k%w:w-1-k%w,y=Math.floor(k/w);
            const thumb=x>=710 && y>=510 && y<705;
            const hook=x>=525 && y>=340 && y<438 && x<602-.40*(y-418);
            const index=x>=555 && y<445 && !hook;
            if(i===9 || !(index||hook||thumb) || (hand.bones.Palm && index))
              throw Error(clip.id+' #'+(i+1)+' moved protected pixel '+x+','+y);
            if(i>=13 && i<43) moving.add(thumb?'thumb':hook?'middle':'index');
          }
        }
        if(moving.size!==3)throw Error('Frozen digits on '+clip.id);
        const ref=surface(1280,720).getContext('2d',{willReadFrequently:true});
        for(const i of clip.frames.keys()){
          art.paint(canvas,clip,i,{pov:true,raw:true});
          const px=ctx.getImageData(0,0,1280,720).data;
          // The wrist can turn the whole sign. Only the hook and thumb may flex.
          const h=clip.frames[i].hands[0];
          if(h.bones.Palm){
            stamp.bend({Middle:h.bones.Middle,Thumb:h.bones.Thumb});
            ref.resetTransform();
            ref.clearRect(0,0,1280,720);
            ref.imageSmoothingQuality='medium';
            ref.translate(0,16);
            ref.transform(...h.matrix);
            ref.scale(unit,unit);
            ref.rotate(h.bones.Palm);
            ref.drawImage(stamp.canvas,(left?-wx:wx-w)-stamp.pad,-wy-stamp.pad);
            const inv=ref.getTransform().inverse();
            const refPx=ref.getImageData(0,0,1280,720).data;
            for(let j=3;j<px.length;j+=4)if(Math.abs(px[j]-refPx[j])>2){
              const k=(j-3)/4, y=wy+inv.b*(k%1280+.5)+inv.d*(Math.floor(k/1280)+.5)+inv.f;
              // The lower arm can be extended below the cuff to fill the screen.
              if(y<1000)throw Error(clip.id+' changed sign contour at #'+(i+1));
            }
          }
          let bottom=0;
          for(let x=0;x<1280;x++)if(px[4*(719*1280+x)+3]>127)bottom++;
          if(bottom<60)throw Error(clip.id+' forearm cut at '+(i+1));
          for(let y=0;y<720;y++)for(let x=left?600:0;x<(left?1280:680);x++){
            if(px[4*(1280*y+x)+3]>127)throw Error(clip.id+' aim blocked at '+(i+1));
          }
        }
      }
    }""")
    return sum(map(len,timings))


def check_turn(page):
    """The exported animation is already the complete Bare motion."""
    source = json.loads((ROOT / "proof/hand_axes/clips.json").read_text(encoding="utf-8"))
    expected = {c["id"]: c for c in source}
    for side in ("left", "right"):
        frames = expected["undertow-" + side]["frames"]
        poses = [f["hands"][0]["pose"] for f in frames]
        assert poses == (
            ["rest"]*2 + ["grasp_reach"]*2 + ["turn_edge"]*2 + ["turn_palm"]*50 +
            ["palm_closing"]*2 + ["palm_closed"]*5 + ["palm_closing"] +
            ["turn_palm"]*3 + ["turn_edge"]*2 + ["grasp_reach"]*2 + ["rest"]*4)
        assert all(len(f["hands"]) == 1 and f["hands"][0]["side"] == side
                   and f["hands"][0]["bones"] == {} for f in frames)
        assert {f["marker"]: f["time"] for f in frames if f["marker"]} == {
            "Turn": .065, "Catch": .15, "Hold": .46, "Release": 1.66, "Crush": 1.82, "Recover": 1.97}
        assert poses.index("palm_closed") == 58
        for f in frames:
            a,b,c,d,_,_ = f["hands"][0]["matrix"]
            assert abs(a-d) < .00001 and abs(b+c) < .00001 and a > 0
    assert page.evaluate("Object.fromEntries(clips.map(c=>[c.id,c]))") == expected
    assert page.evaluate("artKey.previousVersion") == "painted-forearms-v1-1032104c59c9"
    assert page.evaluate("artKey.replacedInvocation") == "painted-forearms-v1-2806c28e2e27"
    assert page.evaluate("artKey.retiredSpread") == "painted-forearms-v1-c38911d9f7bf"
    assert page.evaluate("artKey.previousInvocation") == "painted-forearms-v1-7949ce98d850"
    versions = page.evaluate("artKey.compatibleTimelines")
    previous_ward = page.evaluate("artKey.previousWard")
    assert previous_ward == "painted-forearms-v1-c408f7d4b8d2"
    assert set(versions[previous_ward]) == set(expected)
    pre_ward = {k for k in expected if not k.startswith("ward-")}
    for key in ("488a2834a747", "ca9961ca311e", "57f072d54650"):
        assert set(versions["painted-forearms-v1-" + key]) == pre_ward
    pre_snap = {k for k in pre_ward if not k.startswith("snap-")}
    for key in ("2dc8d3da5422", "7949ce98d850", "c38911d9f7bf", "2806c28e2e27"):
        assert set(versions["painted-forearms-v1-" + key]) == pre_snap
    for key, skipped in (("1032104c59c9", ("invocation-",)), ("6df5f5bc900a", ("invocation-", "single-"))):
        assert set(versions["painted-forearms-v1-" + key]) == {k for k in pre_snap if not k.startswith(skipped)}
    assert page.evaluate("version!==artKey.previousVersion")
    assert page.evaluate("artKey.id") == "painted-rig-v1"
    assert page.evaluate("artKey.previousPaint") == "undertow-v2-gear-ede1c69ade68"
    assert page.evaluate("motionRevision.length===12 && exportReview().motionRevision===motionRevision")
    # Compare every rendered open palm with a single rigid stamp of the
    # approved PNG at the exported wrist, including the first hold and return.
    assert page.evaluate("""()=>{
      if (gear.active()) throw Error('Expected bare preview');
      const actual=surface(1280,720), expected=surface(1280,720);
      const a=actual.getContext('2d',{willReadFrequently:true});
      const b=expected.getContext('2d',{willReadFrequently:true});
      let checked=0;
      for(const c of clips.filter(c=>/^(undertow|invocation)-/.test(c.id))){
        const id='turn_palm-'+c.side, image=art.source(id);
        const stamp=skinSurface(image,{pose:'turn_palm',side:c.side},false);
        if(stamp.bend || stamp.pad || stamp.scale!==1)throw Error('Palm rig present');
        for(const [i,frame] of c.frames.entries()){
          const h=frame.hands[0];
          if(h.pose!=='turn_palm')continue;
          art.paint(actual,c,i,{pov:true});
          b.resetTransform();b.clearRect(0,0,1280,720);
          b.imageSmoothingQuality='medium';
          const [unit,wx,wy]=registration.turn_palm;
          b.translate(0,16);b.transform(...h.matrix);b.scale(unit,unit);
          b.drawImage(stamp.canvas,c.side==='left'?-wx:wx-image.width,-wy);
          const pixels=ctx=>new Uint32Array(ctx.getImageData(0,0,1280,720).data.buffer);
          const got=pixels(a), want=pixels(b);
          let bottom=0;
          for(let k=got.length-1280;k<got.length;k++)if((got[k]>>>24)>127)bottom++;
          if(bottom<60)throw Error(c.id+' #'+(i+1)+' detached forearm');
          const inverse=b.getTransform().inverse(), moving=Object.keys(h.bones).length>0;
          const nails=new Set();
          let changed=0;
          for(let j=0;j<want.length;j++) if(got[j]!==want[j]){
            // Compare against the same rigid wrist transform. Only the four
            // free fingertips are allowed to move, never the thumb or palm.
            const px=j%1280+.5, py=Math.floor(j/1280)+.5;
            const x=wx+(c.side==='left'?1:-1)*(inverse.a*px+inverse.c*py+inverse.e);
            const y=wy+inverse.b*px+inverse.d*py+inverse.f;
            if(y>=1000)continue; // Forearm continuation starts below the cuff.
            if(!moving || x<630 || y>670 || (x<750 && y>560) || (x<805 && y>580))
              throw Error(c.id+' #'+(i+1)+' unexpected difference '+x+','+y);
            // Each nail has its own exposed area when the fingers spread.
            if(y<425 && x<780)nails.add('Index');
            if(y<425 && x>805)nails.add('Middle');
            if(y>445 && y<510 && x>893)nails.add('Ring');
            if(y>545 && y<595 && x>906)nails.add('Little');
            changed++;
          }
          if(moving && !changed)throw Error(c.id+' #'+(i+1)+' frozen fingertips');
          if(moving && (i===26 || i===27) && nails.size!==4)
            throw Error(c.id+' #'+(i+1)+' missing nail motion '+[...nails]);
          checked++;
        }
      }
      return checked;
    }""") == 106 + sum(f["hands"][0]["pose"] == "turn_palm" for c in source
                       if c["id"].startswith("invocation-") for f in c["frames"])
    # Check the painted outline, not only the wrist origin. The previous
    # registration dropped by 50 screen pixels on the way into Turn Edge.
    for side in ("left", "right"):
        tops = page.evaluate("""side=>{
          const c=clips.find(clip=>clip.id==='undertow-'+side);
          const target=surface(1280,720), ctx=target.getContext('2d',{willReadFrequently:true});
          return [4,5,69,70,71,72].map(n=>{
            art.paint(target,c,n-1,{pov:true});
            const data=ctx.getImageData(0,0,target.width,target.height).data;
            for(let i=3;i<data.length;i+=4) if(data[i]>=128) return Math.floor(i/(4*target.width));
            throw Error('Empty frame '+n+' in '+c.id);
          });
        }""", side)
        assert abs(tops[0]-tops[1]) <= 16, (side,tops)
        assert max(abs(tops[2]-tops[3]),abs(tops[4]-tops[5])) <= 6, (side,tops)

    lib = ROOT / "lab/hand_library/painted_rig"
    rig = json.loads((lib / "poses.json").read_bytes())
    fits = json.loads((ROOT / "tools/hand_axes/pose-fits.json").read_bytes())
    assert page.evaluate("fittings") == fits
    assert len(rig["frames"]) == 15 and rig["version"] == page.evaluate("artRevision")
    names = {f["pose"]+"-"+side for f in rig["frames"] for side in ("left", "right")}
    assert len(names) == 30 and names == set(page.evaluate("ids")) == set(fits)
    assert page.evaluate("drawingSizes") == {name: [1254, 1254] for name in names}
    revised = page.evaluate("revisedDrawings")
    assert len(set(revised)) == 6 and set(revised) <= names
    for frame in rig["frames"]:
        pose = frame["pose"]
        source = (lib / frame["file"]).read_bytes()
        assert hashlib.sha256(source).hexdigest() == frame["sha256"]
        encoded = page.evaluate("""p=>{
            if(sprites[p+'-left']!==sprites[p+'-right'])throw Error('Different source '+p);
            const [unit,lx,ly,rx,ry]=registration[p];
            if(!(unit>0) || lx!==rx || ly!==ry)throw Error('Different wrist '+p);
            return sprites[p+'-left'].split(',')[1];
        }""", pose)
        assert base64.b64decode(encoded) == source, pose
    return sum(row[slot]["hidden"] for row in fits.values() for slot in ("index", "middle", "thumb", "cuff"))


def check_ink(page):
    """Keep the original Idle, alpha and both rim lights. Reject obsolete ink paths."""
    assert page.evaluate("inkRevision.length===12 && exportReview().inkRevision===inkRevision")
    results = page.evaluate("""async ()=>{
      const report=[];
      for (const id of ids) {
        const img=new Image();
        img.src=sprites[id];
        await img.decode();
        const [w,h]=drawingSizes[id];
        const pixels=image=>{
          const ctx=surface(w,h).getContext('2d',{willReadFrequently:true});
          ctx.drawImage(image,0,0);
          return ctx.getImageData(0,0,w,h).data;
        };
        const raw=pixels(orientPose(img,id)), shown=pixels(art.source(id));
        const original=pixels(img), right=id.endsWith('-right');
        if(ink[id].length)throw Error('Legacy overlap paths on '+id);
        let edgeLight=0;
        for(let y=0;y<h;y++)for(let x=0;x<w;x++){
          const i=4*(y*w+x), j=4*(y*w+(right?w-1-x:x));
          if(raw[j+3]!==original[i+3])throw Error(id+' changed matte at '+x+','+y);
          if(original[i+3]<224)continue;
          const mint=original[i+1]>original[i] && original[i+2]>original[i];
          if(!right || !mint){
            for(let k=0;k<3;k++)if(Math.abs(raw[j+k]-original[i+k])>1)
              throw Error(id+' repainted skin or nail at '+x+','+y);
          }
          if(mint && original[i+1]>original[i]+20){
            if(right && !(raw[j+2]>raw[j] && raw[j]>raw[j+1]))
              throw Error(id+' lost violet rim at '+x+','+y);
            edgeLight++;
          }
        }
        const nearEdge=(x,y)=>{
          for(let by=Math.max(0,y-6);by<=Math.min(h-1,y+6);by++){
            for(let bx=Math.max(0,x-6);bx<=Math.min(w-1,x+6);bx++){
              if((bx-x)**2+(by-y)**2<=36 && raw[(by*w+bx)*4+3]<128)return true;
            }
          }
          return false;
        };
        let changed=0, alpha=0, rim=0, darkened=0, leak=null;
        for(let i=0;i<raw.length;i+=4){
          if(raw[i+3]!==shown[i+3])alpha++;
          if(raw[i]===shown[i] && raw[i+1]===shown[i+1] && raw[i+2]===shown[i+2])continue;
          changed++;
          if(raw[i+1]>raw[i]+20 || raw[i+2]>raw[i]+38)rim++;
          const x=(i/4)%w, y=Math.floor(i/(4*w));
          const edge=nearEdge(x,y);
          if(!edge)leak??=[x,y];
          // Ignore faint coverage and rounding when counting visible ink.
          const drop=raw[i]+raw[i+1]+raw[i+2]-shown[i]-shown[i+1]-shown[i+2];
          if(raw[i+3]>=128 && drop>=24)darkened++;
        }
        report.push({id,changed,alpha,rim,edgeLight,darkened,leak});
      }
      return report;
    }""")
    expected = {pose + "-" + side for side in ("left", "right") for pose in (
        "rest", "clasp", "push", "channel", "grasp_reach", "grasp_curl", "grasp_squeeze",
        "grasp_crush", "turn_edge", "turn_palm", "palm_closing", "palm_closed", "snap_press", "snap_strike", "ward_seal")}
    assert len(results) == 30 and {r["id"] for r in results} == expected
    for row in results:
        assert row["alpha"] == 0 and row["rim"] == 0 and row["leak"] is None, row
        assert row["edgeLight"] > 5000, row
        if row["id"].startswith("rest-"):
            assert row["changed"] == 0, row
            continue
        assert row["darkened"] >= 32, row


def check_frames(page, hidden, single_samples):
    """Check every preview frame and compare each slot to an unequipped render."""
    stats=page.evaluate("""()=>{
      const issues=[];
      let checked=0, rendered=0, count=0, occluded=0,smallest=100000;
      const start=performance.now();
      const artframe=surface(360,216);
      const ctx=artframe.getContext('2d',{willReadFrequently:true});
      const paint=(clip,i)=>{
        art.paint(artframe,clip,i,{mini:true,wrists:true});
        return ctx.getImageData(0,0,artframe.width,artframe.height).data;
      };
      for(const c of clips)for(const [i,frame] of c.frames.entries()){
        const withGear=paint(c,i);
        gear.toggle();
        const bare=paint(c,i);
        gear.toggle();
        let delta=0;
        for(let j=0;j<withGear.length;j+=4) if(Math.abs(withGear[j]-bare[j])>5) delta++;
        if(delta<20)issues.push([c.id,i,delta]);
        rendered++;
        checked+=frame.hands.length;
      }
      for(const id of ids){
        const [w,h]=drawingSizes[id], layer=surface(w,h), side=id.split('-')[1];
        const c=layer.getContext('2d',{willReadFrequently:true});
        const draw=()=>{c.clearRect(0,0,w,h);gear.draw(c,id);return c.getImageData(0,0,w,h).data};
        const full=draw();
        for(const slot of slotNames){
          gear.set(side,slot,false);
          const without=draw();
          gear.set(side,slot,true);
          let delta=0;
          for(let j=0;j<full.length;j+=4)if(full[j]!==without[j]||full[j+1]!==without[j+1]||
              full[j+2]!==without[j+2]||full[j+3]!==without[j+3])delta++;
          const hidden=fitting(id,slot).hidden;
          if(hidden?delta!==0:delta<20)issues.push([id,slot,delta]);
          if(!hidden)smallest=Math.min(smallest,delta);
          if(hidden)occluded++;
          count++;
        }
      }
      return {elapsed:performance.now()-start,rendered,checked,count,smallest,occluded,issues};
    }""")
    assert not stats["issues"], stats
    assert (stats["rendered"], stats["checked"], stats["count"], stats["occluded"]) == (1302+single_samples, 1869+single_samples, 120, hidden)
    print(f"Compared all {stats['rendered']:,} frames, {120-hidden} visible fittings and {hidden} occluded fittings.")


def check_wide_sleeves(page):
    # Check the opaque forearm below the cuff against each cloth's actual alpha.
    # The intentionally irregular lip belongs inside the first 0.66 wrist radii.
    issues = page.evaluate("""() => {
      const failures=[];
      if(trialNames.length!==152 || ids.length!==30)throw Error('Missing sleeve registrations');
      // Reuse a tight crop around every opaque forearm below the wrist.
      // The untouched reference wrist registers all trial cuts in a fresh session.
      const arms=ids.map(id=>{
        const [w,h]=drawingSizes[id],f=fitting(id,'cuff',true);
        const src=art.source(id),can=surface(w,h),c=can.getContext('2d',{willReadFrequently:true});
        c.drawImage(src,0,0);
        const a=c.getImageData(0,0,w,h).data,dx=Math.cos(f.angle*deg),dy=Math.sin(f.angle*deg);
        let l=w,r=-1,t=h,b=-1;
        const indices=[];
        for(let y=0;y<h;y++)for(let x=0;x<w;x++){
          if(a[4*(y*w+x)+3]<=127||(x-f.x)*dx+(y-f.y)*dy>=-f.radius*.66)continue;
          l=Math.min(l,x);r=Math.max(r,x);t=Math.min(t,y);b=Math.max(b,y);
          indices.push(y*w+x);
        }
        can.width=Math.max(1,r-l+1);
        can.height=Math.max(1,b-t+1);
        const offsets=indices.map(i=>4*((Math.floor(i/w)-t)*can.width+i%w-l)+3);
        return {id,c,src,l,t,offsets,w:can.width,h:can.height};
      });
      for(const name of trialNames)for(const {id,c,src,l,t,w,h,offsets} of arms){
        const {image,matrix}=gear.cloth(id,name);
        c.save();
        c.globalCompositeOperation='copy';
        c.translate(-l,-t);
        c.drawImage(src,0,0);
        c.globalCompositeOperation='destination-out';
        c.transform(...matrix);
        c.drawImage(image,0,0);
        c.restore();
        const data=c.getImageData(0,0,w,h).data;
        const exposed=offsets.filter(i=>data[i]>127);
        if(exposed.length){
          // Report the uncovered region in unmirrored source pixels so the
          // same registration can be corrected for both hands.
          const inv=new DOMMatrix(matrix).inverse();
          const bounds=[Infinity,Infinity,-Infinity,-Infinity];
          for(const i of exposed){
            const p=inv.transformPoint({x:l+(i-3)/4%w+.5,y:t+Math.floor(i/(4*w))+.5});
            bounds[0]=Math.min(bounds[0],p.x);bounds[1]=Math.min(bounds[1],p.y);
            bounds[2]=Math.max(bounds[2],p.x);bounds[3]=Math.max(bounds[3],p.y);
          }
          failures.push([id,name,exposed.length,bounds.map(Math.round)]);
        }
      }
      return failures;
    }""")
    return issues


def check_collection(page, kind, bases):
    js = page.evaluate
    click = page.click
    added = {"rings":30,"cuffs":15,"robes":20}[kind]
    legends = 10 + added
    total = bases + legends
    click("#browseGear")
    assert js("$('collection').open && $('collectionGrid').dataset.type") == kind
    assert page.locator("#collectionGrid button").count() == total
    assert js("""() => {
        const list=lootCatalog[$('collectionGrid').dataset.type];
        return list.every(d=>{
          const btn=$('collectionGrid').querySelector('[data-design="'+d.id+'"]');
          const parent=list.find(p=>p.id===d.baseId && p.rarity==='base');
          return parent && btn && btn.dataset.grade===d.rarity &&
            btn.querySelector('span').textContent===d.name &&
            btn.querySelector('small').textContent.endsWith('Lv. '+d.level) &&
            (d.rarity==='base'?d.id===d.baseId:btn.querySelector('em').textContent.includes(parent.name));
        });
    }""")
    # Selected art should render on demand, leaving off-screen robes unpainted.
    page.wait_for_function("""() => {
        const c=$('collectionGrid').querySelector('[aria-pressed=true] canvas');
        return c.getContext('2d').getImageData(0,0,c.width,c.height).data.some((v,i)=>i%4===3 && v);
    }""")
    if kind == "robes":
        assert js("""() => {
            const c=$('collectionGrid').lastElementChild.querySelector('canvas');
            return !c.getContext('2d').getImageData(0,0,c.width,c.height).data.some(v=>v);
        }""")
        page.focus("#collectionSearch")
        page.keyboard.press("ArrowDown")
        page.keyboard.press("End")
        page.wait_for_function("""() => {
            const btn=$('collectionGrid').lastElementChild,c=btn.querySelector('canvas');
            return document.activeElement===btn &&
              c.getContext('2d').getImageData(0,0,c.width,c.height).data.some((v,i)=>i%4===3 && v);
        }""")
    click('[data-grade-filter="base"]')
    assert page.locator("#collectionGrid button").count() == bases
    assert page.locator("#collectionGrid [data-grade=base]").count() == bases
    click('[data-grade-filter="new"]')
    assert page.locator("#collectionGrid button").count() == added
    assert page.locator("#collectionGrid [data-grade=legendary]").count() == added
    click('[data-grade-filter="legendary"]')
    assert page.locator("#collectionGrid button").count() == legends
    assert page.locator("#collectionGrid [data-grade=legendary]").count() == legends
    if kind == "rings":
        page.fill("#collectionSearch", "anything missing")
        assert page.is_visible("#collectionEmpty") and not page.locator("#collectionGrid button").count()
        click("#clearCollection")
        assert page.locator("#collectionGrid button").count() == total
        page.fill("#collectionSearch", "crown level 81")
        assert page.locator("#collectionGrid button").count() == 1
        page.keyboard.press("ArrowDown")
        assert js("document.activeElement.dataset.design==='beholder'")
        page.keyboard.press("Enter")
    elif kind == "cuffs":
        click('[data-design="dragons"]')
    else:
        page.keyboard.press("Escape")
    assert js("!$('collection').open && view==='drawings' && editingGear")


def check_model_fit(page):
    js = page.evaluate
    click = page.click
    js("()=>{const el=$('fit-dx');el.value=11;el.dispatchEvent(new Event('input'))}")
    assert js("currentPiece().fit.dx===11 && !model.getModelFit('domani')")
    click("#allPoses")
    assert js("$('allPoses').ariaPressed==='true' && +$('fit-dx').value===0")
    js("()=>{const el=$('fit-dx');el.value=7;el.dispatchEvent(new Event('input'))}")
    assert js("""ids.every(id=>combinedFit(id,'index').dx===(id==='rest-left'?18:7)) &&
          model.exportData().modelFits.domani.dx===7 && currentPiece().fit.dx===11""")
    page.select_option("#ringStyle", "band")
    assert js("""!currentPiece().fit && !model.getModelFit('band') && combinedFit('rest-left','index').dx===0 &&
          combinedFit('rest-right','index').dx===7 && $('poseFit').ariaPressed==='true'""")
    page.select_option("#ringStyle", "domani")
    click("#allPoses")
    click("#resetFit")
    assert js("!model.getModelFit('domani') && combinedFit('rest-left','index').dx===11")
    click("#poseFit")
    page.select_option("#drawing", "clasp-left")
    assert js("!currentPiece().fit")
    page.select_option("#copyFitFrom","rest-left")
    click("#copyFit")
    assert js("currentPiece().fit.dx===11 && currentPiece().verdict==='pending' && !currentPiece().note")
    click("#resetFit")
    page.select_option("#drawing", "rest-left")
    assert js("currentPiece().fit.dx===11")
    click("#resetFit")
    assert js("!currentPiece().fit")


def check_robe_roll(page):
    js = page.evaluate
    click = page.click
    roll = page.locator("#fit-roll")

    def set_roll(value):
        roll.evaluate("""(el,value)=>{
            el.value=value;
            el.dispatchEvent(new Event('input'));
        }""", value)

    def painted():
        return js("$('tracePad').toDataURL()")

    assert roll.is_visible() and roll.is_enabled() and page.is_hidden("#fit-tilt")
    assert roll.get_attribute("min") == "-45" and roll.get_attribute("max") == "45"
    assert "thumb" in page.inner_text("#rollHint")
    click("#worn")
    assert roll.is_disabled()
    click("#worn")
    assert roll.is_enabled()
    # Original, sheet and legendary sleeves all support Roll. Rotating the
    # cloth must leave the registered wrist and the cuff placement intact.
    for garment in ("ragged", "vespers", "vest1", "vest118"):
        page.select_option("#robeStyle", garment)
        if garment == "vest118":
            # Compare exactly the same ornament frame across placement edits.
            if not js("relics.paused()"):
                click("#relicPause")
            assert js("relics.paused()")
        assert roll.is_enabled() and page.is_hidden("#fit-tilt")
        original = painted()
        matrix = js("gear.cloth(drawingId,piece,true).matrix")
        cuff = js("fitting(drawingId,'cuff')")
        set_roll(25)
        assert painted() != original, garment
        assert js("currentPiece().fit.roll===25 && fitting(drawingId,piece).roll===25")
        assert js("gear.cloth(drawingId,piece,true).matrix") == matrix
        assert js("fitting(drawingId,'cuff')") == cuff
        assert js("$('rollTotal').value==='+25°' && $('value-roll').textContent==='+25°'")
        assert js("""()=>{const out=exportReview(),roll=out.equipment.sleeveRoll;
            return out.drawings.find(r=>r.id===drawingId).gear[piece].fit.roll===25 &&
              ids.every(id=>robeNames.every(name=>roll[id][name]===(id===drawingId&&name===piece?25:0)));
        }""")
        click("#resetFit")
        assert painted() == original and js("!currentPiece().fit"), garment

    # Keep one local edit while rolling the same legendary design on both
    # hands. Only the displayed total should clamp, never either saved input.
    start = painted()
    set_roll(25)
    local = painted()
    click("#allPoses")
    assert roll.input_value() == "0" and js("$('rollTotal').value==='+25°'")
    roll.press("End")
    assert roll.input_value() == "45" and js("drawingId==='rest-left' && $('rollTotal').value==='+60° max'")
    assert js("""()=>{const out=exportReview(),roll=out.equipment.sleeveRoll;
        return out.modelFits[piece].roll===45 && currentPiece().fit.roll===25 &&
          ids.every(id=>roll[id][piece]===(id===drawingId?60:45) && roll[id].ragged===0);
    }""")
    page.select_option("#drawing","rest-right")
    assert js("fitting(drawingId,piece).roll===45 && !currentPiece().fit")
    right = painted()
    click("#allPoses")
    roll.press("Home")
    assert roll.input_value() == "-45" and js("drawingId==='rest-right' && $('rollTotal').value==='-45°'")
    assert painted() != right
    roll.press("ArrowRight")
    roll.press("ArrowRight")
    assert roll.input_value() == "-43" and js("drawingId==='rest-right'")
    click("#resetFit")
    assert js("!model.getModelFit(piece) && fitting(drawingId,piece).roll===0")
    click("#poseFit")
    page.select_option("#drawing","rest-left")
    assert painted() == local and js("currentPiece().fit.roll===25")
    click("#resetFit")
    assert painted() == start
    page.select_option("#robeStyle","ragged")


def run(browser, url):
    context = browser.new_context(viewport={"width": 1280, "height": 720}, accept_downloads=True)
    page = context.new_page()
    page.set_default_timeout(7000)
    failures = []
    page.on("pageerror", lambda exc: failures.append(str(exc)))
    page.on("requestfailed", lambda req: failures.append(req.url[:100]))
    page.add_init_script("""Object.defineProperty(navigator,'clipboard',
        {value:{writeText:async text=>{window.copied=text}}});""")
    page.goto(url)
    page.wait_for_function("document.querySelectorAll('#sheets button').length===26 && ready")
    click = lambda sel: page.locator(sel).first.click()
    key = page.keyboard.press
    js = page.evaluate
    # The drawing grid and its arrow shortcuts pair each left with its right.
    assert not page.locator("[data-vote], #artNote, #pieceNote, #notes, #toggleNotes, #filter").count()
    assert js("""ids.length===30 && ids.every((id,i)=>i%2 ||
        (id.endsWith('-left') && ids[i+1]===id.replace('-left','-right')))""")
    single_samples = check_single_charge(page) + check_invocation(page) + check_snap(page) + check_ward(page)
    assert js("clips.reduce((n,c)=>n+c.frames.length,0)") == 1302 + single_samples
    assert js("Object.keys(sprites).length===30 && cards.length===22 && clips.length===24")
    assert js("""liveIds.length===26 && liveIds.every(id=>!id.startsWith('snap_')) &&
        liveClips.every(c=>!c.id.startsWith('snap-')) &&
        Object.keys(exportReview().equipment.placements).length===30""")
    hidden = check_turn(page)
    sleeve_issues = check_wide_sleeves(page)
    check_ink(page)
    # Check first load in a fresh tab, then direct navigation between sides.
    book = context.new_page()
    book.set_default_timeout(7000)
    book.goto(url + "#flip/undertow-left")
    book.wait_for_function("ready && view==='flip' && active().id==='undertow-left' && playing && frame>0")
    book.goto(url + "#flip/undertow-right")
    book.wait_for_function("view==='flip' && active().id==='undertow-right' && playing")
    book.keyboard.press("Home")
    for _ in range(4):
        book.keyboard.press("ArrowRight")
    assert book.evaluate("frame===4 && !playing && active().frames[frame].hands[0].pose==='turn_edge'")
    book.keyboard.press("Escape")
    assert book.evaluate("view==='grid' && !location.hash")
    book.emulate_media(reduced_motion="reduce")
    book.goto(url + "#flip/undertow-left")
    book.reload()
    book.wait_for_function("ready && view==='flip' && frame===0 && !playing")
    for kind, marker in (("single","Release"), ("invocation","Invoke"), ("ward","Ward")):
        for side in ("left","right"):
            book.goto(url + "#flip/" + kind + "-" + side)
            book.wait_for_function(f"active().id==='{kind}-{side}' && frame===0 && !playing")
            release = book.evaluate("name=>active().frames.findIndex(f=>f.marker===name)", marker)
            book.select_option("#phases", str(release))
            assert book.evaluate("frame") == release
            book.keyboard.press("ArrowLeft")
            book.keyboard.press("ArrowRight")
            assert book.evaluate("active().frames[frame].marker") == marker
    for route, mode in (("flip/snap-left","grid"), ("gear/snap_press-left","drawings"), ("game/snap-right","game")):
        book.goto(url + "#" + route)
        book.wait_for_function(f"view==='{mode}' && !location.hash.includes('snap')")
    book.close()
    # IntersectionObserver can flag an already rendered frame for repaint.
    assert js("""cards.every(({canvas:c})=>c.getContext("2d").getImageData(0,0,c.width,c.height)
          .data.some((v,i)=>i%4===3 && v>0))""")
    page.wait_for_function('wall>0')
    click("#pauseGrid")
    assert not js("gridPlaying")
    assert js("view==='grid' && !gear.active()")
    assert js("all('[data-toggle-gear]').every(b=>b.textContent==='Bare' && b.ariaPressed==='false')")
    assert page.locator('#originalsOpen, #originalHands').count() == 0
    key("g")
    assert js("gear.active()")
    check_frames(page, hidden, single_samples)
    # Review a single ring and check toggles on its own hand and in motion.
    assert js("gear.active()")
    poster = js("cards[0].canvas.toDataURL()")
    key("g")
    assert js("!gear.active()") and js("cards[0].canvas.toDataURL()") != poster
    key("g")
    assert js("gear.active()") and js("cards[0].canvas.toDataURL()") == poster
    page.goto(url + "#gear/rest-left")
    page.wait_for_function("view==='drawings' && editingGear && piece==='middle'")
    assert js("slotNames.length===4 && ids.length===30 && !currentPiece().fit")
    assert js("Object.values(exportReview().equipment.styles).flatMap(Object.values)") == ["domani"]*6
    key("1")
    full = js("$('tracePad').toDataURL()")
    check_model_fit(page)
    assert js("$('tracePad').toDataURL()") == full
    page.select_option("#metalColor","brass")
    gold = js("$('tracePad').toDataURL()")
    assert gold != full
    page.select_option("#gemColor","ruby")
    assert js("$('tracePad').toDataURL()") != gold
    assert js("gear.colors('domani')") == {"metal":"brass","gem":"ruby"}
    page.select_option("#ringStyle", "band")
    assert js("$('tracePad').toDataURL()") != full
    assert js("gear.style('right','index')==='domani' && gear.style('left','index')==='band'")
    assert page.is_hidden("#gemColor") and page.input_value("#metalColor") == "original"
    page.select_option("#ringStyle", "domani")
    assert page.input_value("#gemColor") == "ruby"
    page.select_option("#metalColor","original")
    page.select_option("#gemColor","original")
    assert js("$('tracePad').toDataURL()") == full
    check_collection(page,"rings",40)
    assert js("!$('collection').open && gear.style('left','index')==='beholder'")
    assert page.is_visible("#legendPalette") and page.is_hidden("#jewelPanel")
    assert not js("gear.setColors('beholder',{metal:'iron',gem:'onyx'})")
    key("4")
    page.select_option("#metalColor","bone")
    page.select_option("#gemColor","sapphire")
    assert js("gear.colors('cuff')") == {"metal":"bone","gem":"sapphire"}
    assert js("gear.colors('domani')") == {"metal":"original","gem":"original"}
    page.select_option("#metalColor","original")
    page.select_option("#gemColor","original")
    check_collection(page,"cuffs",40)
    assert page.is_visible("#legendPalette") and page.is_hidden("#jewelPanel")
    assert js("gear.style('right','cuff')==='cuff' && gear.style('left','cuff')==='dragons'")
    assert js("exportReview().equipment.cuffs") == {"left":"dragons","right":"cuff"}
    assert js("""()=>{
        const saved=gear.outfit();
        gear.setStyle('left','cuff','hide');gear.setStyle('left','index','reed');
        gear.restore(saved);
        const {cuffs,...legacy}=saved;
        gear.restore(legacy);
        return gear.style('left','cuff')==='dragons' && gear.style('left','index')==='beholder' &&
          !gear.setStyle('left','index','dragons') && !gear.setStyle('left','cuff','beholder');
    }""")
    page.select_option("#cuffStyle","cuff")
    key("1")
    page.select_option("#ringStyle","domani")
    assert js("$('tracePad').toDataURL()") == full
    key("5")
    assert js("gear.robe()==='ragged' && piece==='ragged'")
    check_collection(page,"robes",124)
    check_robe_roll(page)
    original = js("exportReview().equipment")
    untinted = js("$('tracePad').toDataURL()")
    page.fill("#dyeHex","#ad263b")
    key("Enter")
    assert js("gear.dye().custom && gear.dye().color==='#ad263b'")
    assert js("$('tracePad').toDataURL()") != untinted
    click("#resetDye")
    assert js("$('tracePad').toDataURL()") == untinted
    js("()=>{const el=$('fit-dx');el.value=12;el.dispatchEvent(new Event('input'))}")
    fitted = js("exportReview().equipment")
    assert fitted["placements"] == original["placements"]
    assert len(fitted["sleeves"]) == 30
    assert fitted["sleeves"]["rest-left"]["ragged"][4] == original["sleeves"]["rest-left"]["ragged"][4]+12
    assert fitted["sleeves"]["rest-left"]["vespers"] == original["sleeves"]["rest-left"]["vespers"]
    assert fitted["sleeves"]["rest-right"] == original["sleeves"]["rest-right"]
    # Editing Ragged cannot move any other sleeve or the bracelet.
    assert len(fitted["wideTrials"]) == 30
    assert fitted["wideTrials"] == original["wideTrials"]
    page.select_option("#robeStyle","raven")
    for pattern in ["raven", "shroud", "choir", "moth", "pelt", "ossuary", "orrery"]:
        assert js("piece") == pattern
        fixed = pattern in ("ossuary","orrery")
        assert page.is_visible("#dyePanel") != fixed
        assert page.is_visible("#legendPalette") == fixed
        assert js("effectiveFit(drawingId,piece).dx===0 && !currentPiece().fit")
        key("r")
    assert js("piece==='vest1'")
    js("()=>{const el=$('fit-angle');el.value=9;el.dispatchEvent(new Event('input'))}")
    assert js("currentPiece().fit.angle===9 && currentPiece().fit.dx===0")
    assert js("exportReview().equipment.sleeves") == fitted["sleeves"]
    click("#resetFit")
    assert js("!currentPiece().fit && effectiveFit(drawingId,piece).dx===0")
    native = js("$('tracePad').toDataURL()")
    assert page.input_value("#dyeMode") == "original"
    assert page.input_value("#dyeColor") == js("robePigment('vest1').toLowerCase()")
    assert page.is_disabled("#resetDye")
    assert page.input_value("#dyeHex") == js("robePigment('vest1').toUpperCase()")
    page.select_option("#dyeMode","multiply")
    assert js("$('tracePad').toDataURL()") != native
    page.select_option("#dyeMode","original")
    assert js("gear.dye().mode==='original'")
    assert js("$('tracePad').toDataURL()") == native
    page.fill("#dyeHex","#9340bd")
    key("Enter")
    violet = js("$('tracePad').toDataURL()")
    assert violet != native
    page.select_option("#robeStyle","vest118")
    assert page.is_visible("#legendPalette") and page.is_hidden("#dyePanel")
    fixed_cloth = js("$('tracePad').toDataURL()")
    page.select_option("#robeStyle","vespers")
    assert js("piece==='vespers'&&gear.robe()==='vespers'&&!currentPiece().fit")
    page.fill("#dyeHex","268882")
    key("Enter")
    assert js("gear.dye('vest1').color==='#9340bd' && gear.dye('vespers').color==='#268882'")
    assert js("gear.dye('vest1').custom && !gear.dye('ragged').custom")
    assert js("!Object.hasOwn(gear.outfit().clothDyes,'vest118')")
    page.select_option("#robeStyle","vest118")
    assert js("$('tracePad').toDataURL()") == fixed_cloth
    page.select_option("#robeStyle","vest1")
    assert js("$('tracePad').toDataURL()") == violet
    click("#worn")
    click("#resetDye")
    assert js("gear.robe()==='none' && !gear.dye('vest1').custom")
    click("#worn")
    assert js("$('tracePad').toDataURL()") == native
    assert page.input_value("#dyeMode") == "original"
    page.select_option("#robeStyle","vespers")
    assert page.input_value("#dyeColor") == "#268882"
    click("#resetDye")
    page.select_option("#robeStyle",js("lootCatalog.robes.at(-1).id"))
    key("r")
    assert js("gear.robe()==='none'")
    key("r")
    assert js("piece==='ragged'&&currentPiece().fit.dx===12")
    click("#resetFit")
    # Explicit resets can override a legacy user's shared tint. They must
    # be neutral and limited to the three garments edited above.
    restored = js("exportReview().equipment")
    for name,dye in restored["clothDyes"].items():
        assert name in ("ragged","vest1","vespers") and dye == original["fallbackDye"]
    assert restored == {**original, "clothDyes":restored["clothDyes"]}
    # A legacy shared tint can have the same hex as the placeholder. A
    # Multiply choice remains intentional, including after an explicit reset.
    assert js("""()=>{
        const saved=gear.outfit();
        gear.restore({robe:'vest1',clothDyes:{},dye:{color:'#9340bd',mode:'multiply'}});
        gear.resetDye();
        gear.restore(JSON.parse(JSON.stringify(gear.outfit())));
        const shared=gear.dye('vest2');
        const ok=!gear.dye().custom && shared.custom && shared.mode==='multiply' && shared.color==='#9340bd';
        gear.restore(saved);
        return ok;
    }""")
    key("4")
    assert js("!$('fit-tilt').parentElement.hidden && $('rollHint').hidden && +$('fit-roll').max===180")
    js("()=>{const el=$('fit-angle');el.value=18;el.dispatchEvent(new Event('input'))}")
    assert js("exportReview().equipment.sleeves") == original["sleeves"]
    click("#resetFit")
    key("5")
    click("#worn")
    key("4")
    assert js("$('tracePad').toDataURL()") == full
    assert js("ids.flatMap(id=>slotNames.map(s=>fitting(id,s))).filter(f=>f.hidden).length") == hidden
    for i, slot in enumerate(["index", "middle", "thumb", "cuff"]):
        key(str(i+1))
        assert js("piece") == slot
        card = js("$('tracePad').toDataURL()")
        click("#worn")
        assert js("!gear.on('left',piece) && gear.on('right',piece)")
        assert js("$('tracePad').toDataURL()") != card
        click("#worn")
        assert js("$('tracePad').toDataURL()") == card

    key("3")
    # Existing review records survive position changes, reset and export.
    js("savePiece({verdict:'fix',note:'Solo il pollice, avvicinare il castone'})")
    js("""()=>{const el=$('fit-roll');el.value=-15;el.dispatchEvent(new Event('input'))}""")
    assert js("currentPiece().fit.roll===-15")
    click("#resetFit")
    assert js("!currentPiece().fit && currentPiece().verdict==='fix' && currentPiece().note")
    click("#allPoses")
    x, y = js("""()=>{
        const f=fitting(drawingId,piece),[u,v]=tracing.project(drawingId,[f.x,f.y]);
        const {x,y}=$('tracePad').getBoundingClientRect();
        return [x+u,y+v]
    }""")
    page.mouse.move(x, y)
    page.mouse.down()
    page.mouse.move(x+6, y+5, steps=3)
    page.mouse.up()
    assert js("piece==='thumb' && currentPiece().fit.dx>0 && currentPiece().fit.dy>0")
    assert js("$('poseFit').ariaPressed==='true' && !model.getModelFit('domani')")
    adjusted = js("currentPiece()")
    page.select_option("#ringStyle","band")
    assert js("!currentPiece().updatedAt && !currentPiece().fit && !currentPiece().note")
    page.select_option("#ringStyle","domani")
    assert js("currentPiece()") == adjusted
    # Switching slots cancels the active drag instead of reusing its start position.
    page.mouse.down()
    key("4")
    page.mouse.move(x+12, y+10, steps=3)
    page.mouse.up()
    assert js("piece==='cuff' && !currentPiece().fit")
    key("3")
    key("ArrowRight")
    assert js("drawingId==='rest-right' && !currentPiece().updatedAt")
    page.select_option("#drawing", "palm_closed-right")
    key("2")
    assert page.is_disabled("#fit-dx")
    js("savePiece({verdict:'accept'})")
    page.reload()
    page.wait_for_function("ready && view==='drawings' && editingGear && gear.active() && drawingId==='palm_closed-right'")
    assert js("currentPiece().verdict==='accept'")
    assert js("model.getGear('rest-left','thumb@domani')") == adjusted
    click("#artTab")
    click("#leaveDrawing")
    if js("gridPlaying"):
        click("#pauseGrid")
    # Walk through every clip using real controls and wrap both ways.
    click("#bookMode")
    for i in range(js("liveClips.length")):
        page.select_option("#animation", str(i))
        key("End")
        assert js("scope==='frame' && !playing && frame===active().frames.length-1"), i
        assert js("film.querySelector('.current').dataset.loaded==='1'"), i
        key("ArrowRight")
        assert js("frame===0 && film.children.length===active().frames.length")
        key("ArrowLeft")
        assert js("frame===active().frames.length-1")
    key("ArrowDown")
    assert js("current===0")
    key("ArrowUp")
    assert js("current===liveClips.length-1")
    key("Space")
    page.wait_for_function("playing && frame>=1")
    key("Space")
    assert not js("playing")
    key("Escape")
    assert js("view==='grid'")

    # Previously saved clip, frame and drawing metadata still round-trip.
    click("[data-id=undertow-left] .plate")
    key("Home")
    js("model.set(active().id,null,{verdict:'accept',note:'Movimento ok'})")
    js("model.set(active().id,frame,{verdict:'fix',note:'Prima posa'})")
    page.select_option("#phases", label="59 · Crush")
    note = "Dita all’impatto\nÈ qui <img> & ❖"
    js("note=>model.set(active().id,frame,{note})", note)
    assert js("frame===58 && scope==='frame' && !playing")
    main = js("large.toDataURL()")
    tile = js("film.children[frame].firstElementChild.toDataURL()")
    click("#clipGear")
    assert js("large.toDataURL()") != main
    assert js("film.children[frame].firstElementChild.toDataURL()") != tile
    key("g")
    assert js("large.toDataURL()") == main
    page.select_option("#framing","wrists")
    assert js("wrists && !pov && frame===58") and js("large.toDataURL()") != main
    page.select_option("#framing","pov")
    assert js("!wrists && pov && frame===58")
    page.select_option("#framing","hands")
    click("#zoom")
    page.locator("#large").dblclick()
    assert js("frame===58 && scope==='frame' && zoom===1 && !playing")
    key("f")
    page.wait_for_function("!!document.fullscreenElement && view==='full'")
    click("#toggleFilm")
    assert page.locator("#film").is_visible()
    key("ArrowLeft")
    assert js("frame===57")
    key("ArrowRight")
    assert js("model.get(active().id,frame).note") == note
    key("f")
    page.wait_for_function("!document.fullscreenElement && view==='flip'")
    click("#drawingLinks button")
    assert js("view==='drawings' && drawingId==='palm_closed-left'")
    key("ArrowRight")
    assert js("drawingId==='palm_closed-right'")
    key("ArrowLeft")
    key("Home")
    assert js("drawingId==='rest-left'")
    js("model.setDrawing(drawingId,{verdict:'fix',note:'Solo sul disegno sinistro'})")
    click("#zoomIn")
    box = page.locator("#tracePad").bounding_box()
    def trace():
        page.mouse.move(box["x"]+box["width"]*.25, box["y"]+box["height"]*.4)
        page.mouse.down()
        page.mouse.move(box["x"]+box["width"]*.31, box["y"]+box["height"]*.31, steps=4)
        page.mouse.up()
    trace()
    assert js("currentArt().axes.index.from && finger==='middle'")
    click("#occluded")
    assert js("currentArt().axes.middle==='occluded' && finger==='thumb'")
    trace()
    click("#undoLine")
    assert js("currentArt().axes.thumb===null")
    click("#fitDrawing")
    click("#lines")
    click("#lines")
    click("#fullDrawing")
    page.wait_for_function("document.fullscreenElement===library")
    key("f")
    page.wait_for_function("!document.fullscreenElement")
    key("ArrowRight")
    assert js("!currentArt().updatedAt")
    key("ArrowLeft")
    assert js("currentArt().axes.index.from && currentArt().axes.middle==='occluded'")
    click("#leaveDrawing")
    assert js("frame===58 && scope==='frame' && view==='flip'")
    click("#back")
    for side in ("left", "right", "both", "all"):
        click(f".filters [data-side={side}]")
        expected = js("side=>liveClips.filter(c=>side==='all'||c.side===side).length", side)
        assert page.locator(".tile:visible").count() == expected
    click("#copy")
    page.wait_for_function("typeof window.copied==='string'")
    with page.expect_download() as downloaded:
        click("#export")
    payload = downloaded.value.path().read_bytes()
    data = json.loads(payload)
    assert data == json.loads(js("window.copied"))
    row = next(r for r in data["clips"] if r["id"] == "undertow-left")
    assert row["verdict"] == "accept" and row["note"] == "Movimento ok"
    assert row["frames"][0]["number"] == 1 and row["frames"][0]["verdict"] == "fix"
    assert row["frames"][1]["note"] == note and row["frames"][1]["marker"] == "Crush"
    assert row["frames"][1]["hands"] == [{"side": "left", "pose": "palm_closed"}]
    assert len(data["drawings"]) == 30
    assert data["artRevision"] == "painted-rig-v1"
    assert sum(map(len,data["equipment"]["placements"].values())) == 120
    assert next(r for r in data["drawings"] if r["id"]=="rest-left")["gear"]["thumb@domani"] == adjusted
    assert data["equipment"]["placements"]["rest-left"]["middle"]["hidden"]
    assert len([r for r in data["drawings"] if r["updatedAt"]]) == 1
    assert len([f for c in data["clips"] for f in c["frames"]]) == 2

    page.reload()
    page.wait_for_function("ready")
    assert js("exportReview()") == data
    # Change a previous decision and test wrong-version rejection and merge.
    js("model.set('undertow-left',null,{verdict:'fix'})")
    old = js("exportReview()")
    def upload(contents):
        page.set_input_files("#importFile", {"name": "review.json", "mimeType": "application/json",
                                             "buffer": contents})
    upload(json.dumps({**data, "version": "other"}).encode())
    page.wait_for_function("$('toast').textContent.includes('different animation version')")
    assert js("exportReview()") == old
    js("model.setGear('rest-left','thumb@domani',{fit:null,note:'',verdict:'pending'})")
    upload(payload)
    click("#modalOk")
    page.wait_for_function("$('toast').textContent==='Atelier settings imported'")
    assert js("exportReview()") == data
    for width,height in [(1440,900), (1024,720), (390,780)]:
        page.set_viewport_size({"width":width, "height":height})
        assert js("document.body.scrollWidth <= innerWidth"), width
        click("#drawingsMode")
        assert js("document.body.scrollWidth <= innerWidth"), width
        click("#uses button")
        assert js("view==='flip' && document.body.scrollWidth <= innerWidth"), width
        click("#back")
    # The archive has a separate schema and can be reopened independently.
    if js("Boolean(legacy)"):
        past = context.new_page()
        past.goto(url+"#legacy")
        archived = past.frame_locator("iframe")
        archived.locator("#pose").wait_for()
        assert archived.locator("#pose option").count() == 19
        archived.locator("#hidden").click()
        past.reload()
        archived.locator("#pose").wait_for()
        assert archived.locator("#count").inner_text().startswith("1 / 57")
        past.close()
        assert js("exportReview()") == data
    # Edits to independent hands from alternating tabs must coexist.
    if url.startswith("http:"):
        second = context.new_page()
        second.goto(url+"#drawings")
        second.wait_for_function("view==='drawings'")
        second.click("[data-hand-select=right]")
        second.click("[data-finger=thumb]")
        second.click("#occluded")
        page.wait_for_function("model.getDrawing('rest-right').axes.thumb==='occluded'")
        click("#drawingsMode")
        click("[data-hand-select=left]")
        click("[data-finger=index]")
        click("#clearLine")
        second.wait_for_function("model.getDrawing('rest-left').axes.index===null")
        assert second.evaluate("currentArt().axes.thumb==='occluded'")
        second.close()
    assert not failures, failures
    context.close()
    assert not sleeve_issues, sleeve_issues
    print("Hand Atelier passed on 22 visible clips, 26 visible paintings, 120 archived placements and legacy JSON.")


if __name__ == "__main__":
    default = ROOT/"proof"/"hand_axes"/"Atelier.html"
    target = sys.argv[1] if len(sys.argv)>1 else str(default)
    if not target.startswith(("http://127.0.0.1:", "http://localhost:")):
        target = Path(target).resolve().as_uri()
    with sync_playwright() as pw:
        # Keep PNG comparisons deterministic. Repeated reads can otherwise
        # move one canvas from GPU to software and change channel rounding.
        browser = pw.chromium.launch(headless=True, executable_path=os.getenv("CHROMIUM"),
                                     args=["--disable-accelerated-2d-canvas"])
        try:
            run(browser, target)
        finally:
            browser.close()
