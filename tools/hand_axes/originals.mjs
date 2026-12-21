// The original sleeve study has no fitted coordinates or reviews of its own.
// It can travel with any existing Atelier review without changing its storage key.
import fs from 'node:fs';
import { createHash } from 'node:crypto';

const local = name => new URL(name,import.meta.url);
const read = file => fs.readFileSync(local(file),'utf8');
const atlas = file => fs.readFileSync(local('../../'+file));

export function withOriginals(html) {
  const start = '<!--Originals-->', end = '<!--/Originals-->';
  const first = html.indexOf(start), last = html.indexOf(end);
  if(first>=0 && last>first) html=html.slice(0,first)+html.slice(last+end.length);
  if (!html.includes('id="gridMode"') || !html.includes('</body>')) throw Error('Expected Hand Atelier');
  const original=atlas('game/characters/witch/hands/art/TEX_LegacyHand_Art_Hands.png');
  if(createHash('sha256').update(original).digest('hex')!=='d0151179ade8b2d669f5d68138ee9308fe278c7e8ac5dc0db4e0e022b3071423')
    throw Error('Idle reference changed. Verify the original Three.js painting and its registration.');
  const png = (data,w,h) => {
    if(data.readUInt32BE(16)!==w || data.readUInt32BE(20)!==h) throw Error('Wrong sleeve atlas dimensions');
    return 'data:image/png;base64,'+data.toString('base64');
  };
  // The rendered trial is optional. The static viewer also builds headless.
  const capture=local('../../proof/hand_axes/windup/windup.json');
  let motion='';
  if(fs.existsSync(capture)){
    const data=JSON.parse(fs.readFileSync(capture,'utf8'));
    if(data.times?.join()!=='0,14,15,32,50,66,75')throw Error('Check the windup sampling times');
    for(const hand of ['left','right'])for(const mode of ['native','retro'])for(const set of ['clean','gear']){
      const key=[hand,mode,set].join('-'), frames=data.clips[key];
      if(frames?.length!==data.times.length || !frames.every((f,i)=>
        f===null ? hand==='right'&&i===0 : /^UklGR[A-Za-z0-9+/]+=*$/.test(f[2])))
        throw Error('Incomplete Godot windup '+key);
    }
    motion=JSON.stringify(data);
  }
  const panel = read('originals.html')
    .replace('/*WINDUP_PLAYER*/',()=>read('windup.js'))
    .replace('__WINDUP__',()=>motion)
    .replace('__HANDS__',png(atlas('game/characters/witch/hands/art/bare/TEX_LegacyHand_Bare_Hands.png'),1024,1536))
    .replace('__CHANNEL__',png(atlas('game/characters/witch/hands/art/bare/TEX_LegacyHand_Bare_Channel.png'),1672,941))
    .replace('__ORIGINAL__',png(original,1024,1536));
  // The legacy iframe can itself contain an escaped closing body tag.
  const i=html.lastIndexOf('</body>');
  return html.slice(0,i)+start+panel+end+html.slice(i);
}
