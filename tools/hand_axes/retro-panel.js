// One settings panel serves the gallery, playback controls and the drawing editor.
function setupRetroPanel(retro, changed) {
  const byId=id=>document.getElementById(id);
  const panel=byId('retroPanel'), game=byId('retroGame'), feedback=byId('retroFeedback');
  const framing=byId('framing'), povButton=byId('retroPov'), width=byId('retroWidth');
  const toggles=document.querySelectorAll('[data-toggle-retro]');
  const fields=panel.querySelectorAll('[data-retro-value]');
  const presets=panel.querySelectorAll('[data-preset]');
  const press=(button,on)=>button.setAttribute('aria-pressed',String(on));
  const percent=value=>Math.round(value*100)+'%';
  let opener=null, revision=0, previousFraming='hands';

  function close() {
    if(!opener)return false;
    const owner=opener, focused=panel.contains(document.activeElement);
    opener=null;
    owner.setAttribute('aria-expanded','false');
    panel.hidden=true;
    if(focused)owner.focus({preventScroll:true});
    return true;
  }
  function position() {
    if(!opener)return;
    const r=opener.getBoundingClientRect();
    if(!r.width || r.bottom<=0 || r.top>=innerHeight)return close();
    const {offsetWidth:w,offsetHeight:h}=panel;
    const y=r.bottom+8+h<=innerHeight-8?r.bottom+8:r.top-h-8;
    panel.style.left=Math.max(8,Math.min(innerWidth-w-8,r.right-w))+'px';
    panel.style.top=Math.max(8,Math.min(innerHeight-h-8,y))+'px';
  }
  function sync() {
    revision++;
    for(const toggle of toggles)press(toggle,retro.enabled);
    byId('retroState').textContent=retro.enabled?'On':'Off';
    panel.dataset.enabled=String(retro.enabled);
    for(const input of fields){
      const key=input.dataset.retroValue, value=retro[key];
      input.value=value;
      input.style.setProperty('--fill',percent((value-input.min)/(input.max-input.min)));
      const label=key==='dither'?percent(value):value+(key==='pixels'?' px':'');
      input.previousElementSibling.value=label;
      input.setAttribute('aria-valuetext',label);
    }
    for(const button of presets){
      const setting=retroConfig.presets[button.dataset.preset];
      press(button,retro.enabled && setting.pixels===retro.pixels &&
        setting.levels===retro.levels && Math.abs(setting.dither-retro.dither)<.001);
    }
    const saved=retroConfig.game;
    feedback.hidden=!saved;
    feedback.classList.remove('warn');
    const source=retroConfig.live?'Game':'Snapshot';
    feedback.textContent=saved?source+' · '+saved.pixels+' px · '+saved.levels+' levels · '+percent(saved.dither)+' dither':'';
    byId('retroOffline').hidden=!!retroConfig.live;
    byId('retroView').hidden=byId('book').hidden;
    povButton.textContent=retroConfig.dungeon?'Dungeon · 16:9':'Game view · 16:9';
    press(povButton,framing.value==='pov');
    width.hidden=framing.value!=='pov';
    width.value=retro.width===1280?'1280':'1920';
    position();
  }
  function update(patch) {
    Object.assign(retro,patch);
    sync();
    changed();
  }
  function apply({pixels,levels,dither}) {
    update({enabled:true,pixels,levels,dither});
  }

  for(const toggle of toggles)toggle.onclick=()=>update({enabled:!retro.enabled});
  for(const button of document.querySelectorAll('[data-retro-settings]')){
    button.onclick=()=>{
      if(opener===button)return close();
      close();
      // The drawing editor can itself be the browser's fullscreen root.
      (document.fullscreenElement||document.body).append(panel);
      opener=button;
      opener.setAttribute('aria-expanded','true');
      panel.hidden=false;
      sync();
      panel.scrollTop=0;
      byId('retroPixels').focus({preventScroll:true});
    };
  }
  byId('retroClose').onclick=close;
  for(const input of fields)input.oninput=()=>update({enabled:true,[input.dataset.retroValue]:input.valueAsNumber});
  for(const button of presets)button.onclick=()=>apply(retroConfig.presets[button.dataset.preset]);
  byId('retroDefaults').onclick=()=>apply(retroConfig.defaults);
  const file=byId('retroFile');
  byId('retroLoad').onclick=()=>file.click();
  file.onchange=async()=>{
    const input=file.files[0],requested=revision;
    file.value='';
    if(!input)return;
    try{
      if(input.size>1024*1024)throw Error();
      const data=JSON.parse(await input.text());
      if(requested!==revision)return;
      if(data?.version!==1||!Object.keys(retroConfig.ranges).some(key=>Number.isFinite(data.video?.[key])))throw Error();
      retroConfig.game=retroValues(data.video);
      apply(retroConfig.game);
    }catch{flash('Choose a game tuning.json with video settings')}
  };
  game.onclick=async ()=>{
    if(game.disabled)return;
    game.disabled=true;
    game.textContent='Loading…';
    const requested=revision;
    try{
      const values=await reloadRetroGame();
      // A slow file read must not undo newer manual adjustments.
      if(requested!==revision)return;
      if(!values)throw Error();
      apply(values);
    }catch{
      if(requested!==revision)return;
      feedback.hidden=false;
      feedback.classList.add('warn');
      feedback.textContent='No saved game settings. Your values are unchanged.';
      position();
    }finally{
      game.disabled=false;
      game.textContent='Game settings';
    }
  };
  povButton.onclick=()=>{
    if(framing.value!=='pov'){
      previousFraming=framing.value;
      framing.value='pov';
    }else framing.value=previousFraming;
    framing.dispatchEvent(new Event('change'));
    sync();
  };
  width.onchange=()=>update({width:Number(width.value)});
  panel.onkeydown=e=>{
    if(e.key===' ' || (e.target.matches('input,select') && /^(Arrow|Page|Home|End)/.test(e.key)))
      e.stopPropagation();
  };
  for(const pair of document.querySelectorAll('.retroPair')){
    pair.onkeydown=e=>{if(e.key===' ')e.stopPropagation()};
  }
  document.addEventListener('pointerdown',e=>{
    if(opener && !panel.contains(e.target) && !opener.parentNode.contains(e.target))close();
  },true);
  document.addEventListener('fullscreenchange',close);
  window.addEventListener('resize',position);
  document.addEventListener('scroll',e=>{if(opener && e.target!==panel)position()},true);
  sync();
  return {sync,close};
}
