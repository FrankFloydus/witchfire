"""Round-trip owner corrections from the web editor to isolated Godot layers."""
import json
import os
from pathlib import Path
import sys
import tempfile
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/hand_axes"))
import export_game


def review():
    with sync_playwright() as pw:
        browser = pw.chromium.launch(headless=True, executable_path=os.getenv("CHROMIUM"),
                                     args=["--disable-accelerated-2d-canvas"])
        page = browser.new_page(reduced_motion="reduce")
        page.goto((export_game.BUILD/"Atelier.html").as_uri()+"#gear/rest-left")
        page.wait_for_function("ready")
        data = page.evaluate("""() => {
          model.setGear('rest-left','thumb@domani',{fit:{...gearDefaults,dx:10,roll:23},note:'Private note'});
          model.setModelFit('ashband',{...gearDefaults,dx:7});
          model.setModelFit('vest136',{...gearDefaults,roll:55});
          relics.select('vest136','motion');
          relics.select('beholder','original');
          relics.select('dragons','glow');
          gear.setColors('ashband',{metal:'gold'});
          gear.setColors('domani',{gem:'emerald'});
          gear.setRobe('vest1');
          gear.setDye('#477098','painted');
          gear.setRobe('vest2');
          if(gear.dye().color==='#477098')throw Error('Leaked dye');
          gear.setDye('#ba4731','painted');
          gear.restore({robe:'vest1',dye:{color:'#9340bd',mode:'painted'}});
          if(gear.dye().color!=='#477098'||gear.colors('ashband').metal!=='gold')
            throw Error('Legacy outfit discarded newer model colours');
          model.setGear('rest-left','cuff',{fit:{...gearDefaults,dy:-4}});
          model.setGear('rest-left','ragged',{fit:{...gearDefaults,angle:15,scale:1.04,roll:-33,
            scaleX:1.08,scaleY:.83}});
          model.setModelFit('vest119',{...gearDefaults,roll:23});
          model.setModelFit('ossuary',{...gearDefaults,roll:-28,scaleX:.85,scaleY:1.1});
          model.setGear('rest-left','ossuary',{fit:{...gearDefaults,roll:-32,scaleX:1.06,scaleY:.91}});
          model.setCuffLayer(null,'vest119',-1);
          model.setCuffLayer('rest-right','vest119',1);
          model.setCuffPair(null,'vest119','dragons',1);
          model.setCuffPair(null,'vest119','manacle',-1);
          model.setCuffPair(null,'ragged','dragons',-1);
          model.setCuffPair('rest-left','vest119','dragons',-1);
          model.setCuffPair('rest-right','ragged','dragons',1);
          model.setCuffPair('channel-left','ragged','manacle',-1);
          function checkOrder(pose,robe,left,right,expectedLeft,expectedRight){
            gear.setStyle('left','cuff',left);
            gear.setStyle('right','cuff',right);
            if(cuffLayer(pose+'-left',robe)!==expectedLeft || cuffLayer(pose+'-right',robe)!==expectedRight)
              throw Error('Cuff order on '+pose+' '+robe+' with '+left+' and '+right);
          }
          checkOrder('rest','vest119','dragons','dragons',-1,1);
          checkOrder('channel','vest119','dragons','manacle',1,-1);
          checkOrder('rest','vest119','cuff','manacle',-1,-1);
          checkOrder('rest','ragged','dragons','dragons',-1,1);
          checkOrder('channel','ragged','manacle','manacle',-1,1);
          checkOrder('rest','vespers','dragons','dragons',1,1);
          model.setCuffPair('rest-right','vest119','manacle',1);
          checkOrder('rest','vest119','manacle','manacle',-1,1);
          model.setCuffPair('rest-right','vest119','manacle',null);
          checkOrder('rest','vest119','manacle','manacle',-1,-1);
          model.setCuffPair(null,'vest119','cuff',-1);
          checkOrder('rest','vest119','cuff','cuff',-1,-1);
          model.setCuffPair(null,'vest119','cuff',null);
          checkOrder('rest','vest119','cuff','cuff',-1,1);
          model.setGear('rest-left','vest119',{fit:{...gearDefaults,roll:12}});
          model.setGear('turn_edge-left','middle',{fit:{...gearDefaults,dx:-90}});
          model.setDrawing('rest-right',{axes:{index:'occluded',middle:null,thumb:null}});
          gear.setPalettes([{name:'Catacombs',colors:['#abbc45','#361340']}]);
          gear.setColors('domani',{metal:'#abbc45',gem:'#361340'});
          return exportReview();
        }""")
        browser.close()
        return data


def run():
    data = review()
    with tempfile.TemporaryDirectory() as work:
        export_game.DEST = Path(work)
        path = Path(work)/"paint/BAKE_Wardrobe.json"
        export_game.export()
        base = json.loads(path.read_bytes())
        assert len(base["poses"]) == 30 and len(base["cloth"]) == 308
        assert [len(base["catalog"][k]) for k in ("rings","cuffs","robes")] == [80,65,154]
        for kind, designs in base["catalog"].items():
            assert {d["rarity"] for d in designs} == {"base","legendary"}
            bases = {d["id"] for d in designs if d["rarity"] == "base"}
            assert len(designs) - len(bases) == {"rings":40,"cuffs":25,"robes":30}[kind]
            assert all(d["baseId"] in bases for d in designs)
            assert len({d["name"] for d in designs}) == len(designs)
            assert all(1 <= d["level"] <= 100 for d in designs)
        pages = list(path.parent.glob("TEX_Wardrobe_*.png"))
        assert len(pages)>1 and all(p.name in path.with_name("BAKE_WardrobePages.tres").read_text() for p in pages)
        def verify_rect(rect):
            x,y,w,h,index = rect
            assert 0 <= index < len(pages)
            assert w > 0 and h > 0 and 0 < x < x+w < 4096 and 0 < y < y+h < 4096
        for rect in base["cloth"].values():
            verify_rect(rect)
        assert len(base["relics"]) == 93
        for fx in base["relics"].values():
            assert fx["period"] > 0
            for key in ("motion","glow"):
                assert len(fx[key]) == 24
                for rect in fx[key]:
                    verify_rect(rect)
        vigil = base["vigil"]
        assert vigil["fps"] == 24 and len(vigil["tracks"]) == 9
        assert len({tuple(t) for t in vigil["tracks"]}) == 9
        for rect in vigil["frames"]:
            verify_rect(rect)
        for track in vigil["tracks"]:
            assert len(track) == 24*24 and min(track) >= 0 and max(track) < len(vigil["frames"])
            assert {0, 4, 8, 18} <= set(track)  # left, centre, right, closed
        skulls = base["ossuary"]
        assert skulls["fps"] == 24 and skulls["rightOffset"] == 173 and skulls["clearFrame"] == 0
        assert len({tuple(t) for t in skulls["tracks"]}) == 6
        for rect in skulls["frames"]:
            verify_rect(rect)
        for track in skulls["tracks"]:
            assert len(track) == 22*24 and min(track) == 0 < max(track) < len(skulls["frames"])
        for pose in base["poses"].values():
            assert len(pose["ossuary"]) == 6 and all(len(m) == 6 for m in pose["ossuary"])
            assert len(pose["vigil"]) == len(vigil["tracks"])
            assert all(len(m) == 6 for m in pose["vigil"])
            assert set(pose["sleeves"]) == {d["id"] for d in base["catalog"]["robes"]}
            assert all("cuff-"+d["id"] in pose["layers"] for d in base["catalog"]["cuffs"])
            for tile in pose["layers"].values():
                verify_rect(tile["rect"])
                assert min(tile["size"]) > 0
            for slot in ("thumb", "index", "middle"):
                assert sum(k.startswith(slot+"-") for k in pose["layers"]) in (0, 80)
        export_game.export(review=data, gear_only=True)
        result = json.loads(path.read_bytes())
        assert result["palette"]["relicModes"] == {"vest136":"motion","beholder":"original","dragons":"glow"}
        assert result["relics"]["beholder"]["mode"] == "original"
        assert set(result["rolledRelics"]) == {"vest136@55"}
        assert all(p["rolledRelics"] == {"vest136":"vest136@55"} for p in result["poses"].values())
        check = result["poses"]["rest-left"]
        original = base["poses"]["rest-left"]
        for name,matrix in data["equipment"]["sleeves"]["rest-left"].items():
            assert check["sleeves"][name] == matrix
        for name,matrix in data["equipment"]["wideTrials"]["rest-left"].items():
            assert check["sleeves"][name][4:] == matrix[4:]
        assert check["sleeveTiles"]["ragged"] == "ragged-left@-33"
        assert check["sleeveTiles"]["vest119"] == "vest119-left@35"
        assert check["sleeves"]["vest119"] == original["sleeves"]["vest119"]
        assert check["vigil"] != original["vigil"]
        assert check["sleeveTiles"]["ossuary"] == "ossuary-left@-60"
        assert result["modelFits"]["ossuary"]["scaleX"] == .85
        assert result["corrections"]["rest-left"]["gear"]["ossuary"]["scaleY"] == .91
        for id, pose in result["poses"].items():
            sx, sy = (.85*1.06, 1.1*.91) if id == "rest-left" else (.85, 1.1)
            # Chromium rounds DOMMatrix scales to single precision. Check
            # displacement at the far edge of the actual packed tile in px.
            key = pose["sleeveTiles"]["ossuary"]
            w, h = result["cloth"][key][2:4]
            for value, before, factor, length in zip(pose["sleeves"]["ossuary"],
                    base["poses"][id]["sleeves"]["ossuary"], (sx, sx, sy, sy), (w, w, h, h)):
                assert abs(value - before*factor)*length < .001, (id, value, before, factor)
        assert check["ossuary"] != original["ossuary"]
        assert result["ossuary"]["tracks"] == skulls["tracks"]
        assert result["vigil"]["tracks"] == vigil["tracks"]
        for id, pose in result["poses"].items():
            for garment in pose["sleeves"]:
                key = garment+"-"+id.split("-")[-1]
                roll = data["equipment"]["sleeveRoll"][id][garment]
                actual = pose.get("sleeveTiles", {}).get(garment,key)
                assert actual == (f"{key}@{roll}" if roll else key) and actual in result["cloth"]
        assert len(result["cloth"]) == len(base["cloth"]) + 3
        assert check["sleeves"]["ragged"] != original["sleeves"]["ragged"]
        assert check["sleeves"]["vespers"] == original["sleeves"]["vespers"]
        assert check["layers"]["cuff-cuff"]["at"][1] == original["layers"]["cuff-cuff"]["at"][1]-4
        assert check["layers"]["thumb-domani"]["at"] != original["layers"]["thumb-domani"]["at"]
        assert check["layers"]["thumb-band"]["at"] == original["layers"]["thumb-band"]["at"]
        assert check["layers"]["thumb-ashband"]["at"][0] == original["layers"]["thumb-ashband"]["at"][0]+7
        assert result["modelFits"]["ashband"]["dx"] == 7
        assert result["modelCuffLayers"] == {"vest119": -1}
        assert result["corrections"]["rest-right"]["cuffLayers"] == {"vest119": 1}
        assert result["modelCuffPairs"] == {
            "vest119@dragons": 1, "vest119@manacle": -1, "ragged@dragons": -1
        }
        assert {k: v["cuffPairs"] for k, v in result["corrections"].items() if "cuffPairs" in v} == {
            "rest-left": {"vest119@dragons": -1},
            "rest-right": {"ragged@dragons": 1},
            "channel-left": {"ragged@manacle": -1},
        }
        assert result["palette"]["clothDyes"]["vest1"]["color"] == "#477098"
        assert result["palette"]["clothDyes"]["vest2"]["color"] == "#ba4731"
        assert result["palette"]["finishes"]["ashband"]["metal"] == "gold"
        assert result["palette"]["palettes"] == [{"name": "Catacombs", "colors": ["#abbc45", "#361340"]}]
        assert result["palette"]["finishes"]["domani"] == {"metal": "#abbc45", "gem": "#361340"}
        assert "index-domani" not in result["poses"]["rest-right"]["layers"]
        # A large offset moves the jewel outside the overlap with the index.
        # Its bounding box grows, so test the seat and the real rescued pixels.
        pose = "turn_edge-left"
        reference = base["poses"][pose]["layers"]["middle-domani"]
        moved = result["poses"][pose]["layers"]["middle-domani"]
        assert result["corrections"][pose]["gear"]["middle"]["dx"] == -90
        assert moved["at"][0] <= reference["at"][0] - 89 and moved["size"][0] > reference["size"][0], (reference, moved)
        assert b"Private note" not in path.read_bytes()
        atlas = [p.read_bytes() for p in pages]
        export_game.export(gear_only=True)
        assert json.loads(path.read_bytes()) == result and [p.read_bytes() for p in pages] == atlas
        print("Saved fits, cuff combinations and traced occlusion survived the next atlas build.")


if __name__ == "__main__":
    run()
