// Compile the actual Godot screen pass into the self-contained review page.
// The Atelier has no sight texture, damage state or game HUD.
import fs from 'node:fs';
import path from 'node:path';
import { gameVideo } from './game-video.mjs';

export function retroBundle(root,out){
  const read=file=>fs.readFileSync(path.join(root,file),'utf8').replaceAll('\r\n','\n');
  const shaderFile='game/ui/display/SHD_Retro.gdshader';
  const controlsFile='game/ui/hud/UI_Settings.tscn';
  const shader=read(shaderFile);
  const material=read('game/ui/display/MAT_Retro.tres');
  const controls=read(controlsFile);
  function number(text,key){
    const value=Number(text.match(new RegExp('^'+key+' = ([\\d.]+)$','m'))?.[1]);
    if(!Number.isFinite(value))throw Error('Missing Retro parameter '+key);
    return value;
  }
  const value=key=>number(material,'shader_parameter/'+key);
  const defaults={},ranges={},presets={};
  for(const key of ['pixels','levels','dither']){
    const label=key[0].toUpperCase()+key.slice(1);
    const section=controls.split('[node name="'+label+'"')[1]?.split('[node')[0];
    if(!section)throw Error('Missing Retro control '+label);
    ranges[key]=['min_value','max_value','step'].map(n=>number(section,n));
    defaults[key]=value(key);
  }
  for(const [,name,params] of controls.matchAll(/from="(\w+)" to="\." method="_preset" binds=\[([^\]]+)\]/g)){
    const [pixels,levels,dither]=params.split(',').map(Number);
    if(![pixels,levels,dither].every(Number.isFinite))throw Error('Invalid preset '+name);
    presets[name]={pixels,levels,dither};
  }
  if(!['Fine','Classic','Coarse'].every(name=>presets[name]))throw Error('Check Retro presets in '+controlsFile);
  // Keep the production glare function, bottom-up pixel lattice, dither,
  // vignette and quantization in one place. Fail visibly on shader refactors.
  const helpers=shader.indexOf('const float BAYER');
  const start=shader.indexOf('void fragment()');
  const sight=shader.indexOf('if (sight_pitch',start);
  const finish=shader.indexOf('float edge = smoothstep',sight);
  if(helpers<0||start<=helpers||sight<=start||finish<=sight)throw Error('Check '+shaderFile+' structure');
  const source='#version 300 es\nprecision highp float;\nprecision highp int;\n'+
    'uniform highp sampler2D scene_color, blurred_scene;\nuniform bool retro;\nuniform float pixels, levels, dither;\n'+
    'const float trauma=0., vignette='+value('vignette').toFixed(6)+', bloom='+value('bloom').toFixed(6)+';\n'+
    'out vec4 COLOR;\n#define SCREEN_UV vec2(gl_FragCoord.x/size.x,1.-gl_FragCoord.y/size.y)\n'+
    shader.slice(helpers,start).replace('textureLod(scene_color,uv,2.0)','texture(blurred_scene,uv)').replace(/uniform float bloom[^;]*;/,'')+
    shader.slice(start,sight).replace('void fragment()', 'void main()')+shader.slice(finish);
  const backdrop=path.join(out,'retro','dungeon.png');
  const dungeon=fs.existsSync(backdrop)?'data:image/png;base64,'+fs.readFileSync(backdrop).toString('base64'):null;
  const lighting=read('game/characters/witch/atelier/paint/SHD_Light.gdshaderinc')
    .replace('uniform bool classic = false;', 'uniform bool classic;')
    .replaceAll('uniform vec3 ', 'const vec3 ');
  const config={defaults,presets,ranges,game:gameVideo(),source,dungeon,lighting,
    bloom:value('bloom'),vignette:value('vignette'),bayer:shader.match(/float\[16\]\(([^)]+)\)/)[1].split(',').map(Number)};
  return 'const retroConfig = '+JSON.stringify(config).replaceAll('<','\\u003c')+';';
}
