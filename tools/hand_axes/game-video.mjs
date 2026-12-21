// The local server and offline packager read the editor's project settings.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// The standalone server lives beside the game checkout, outside tools/hand_axes.
const here=path.dirname(fileURLToPath(import.meta.url));
const project=path.resolve(here,path.basename(here)==='HollowChoir_HandAxes'?'../HollowChoir_Godot':'../..');

export function gameProfile(folder=project) {
  const file=path.join(folder,'data/tuning/TUN_Game.json');
  // An interrupted save can leave just the backup between Godot's two renames.
  for(const source of [file,file+'.bak']){
    try {
      const data=JSON.parse(fs.readFileSync(source,'utf8'));
      if(data?.version!==1||!data.video)return null;
      const values={};
      for(const key of ['pixels','levels','dither']){
        const n=data.video[key];
        if(Number.isFinite(n))values[key]=n;
      }
      if(!Object.keys(values).length)return null;
      const hands={};
      for(const key of ['height','angle','spacing']){
        const n=data.hands?.[key];
        if(Number.isFinite(n))hands[key]=n;
      }
      return {version:1,hands,video:{...values,retro:data.video.retro!==false}};
    } catch (error) {
      if(error.code!=='ENOENT')return null;
    }
  }
  return null;
}

export function gameVideo(folder=project) {
  const profile=gameProfile(folder);
  if(!profile)return null;
  const {retro,...values}=profile.video;
  return values;
}
