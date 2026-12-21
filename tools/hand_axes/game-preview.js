// Both views use one clock, a single 16:9 render and the live outfit.
// Each paired sample was recorded from Motion in tools/hand_axes/game_preview.gd.
function makeGamePreview(){
  const {handRanges}=previewData;
  const library=previewData.clips.filter(activeClip);
  const panel=$('gameView'), canvas=$('gameCanvas'), small=$('drawingPov');
  const dropdown=$('drawingPovClip'), list=$('gameList');
  const fileTab=location.protocol==='file:';
  const local=fileTab||location.protocol==='http:'&&['127.0.0.1:8731','localhost:8731'].includes(location.host);
  const endpoint=fileTab?'http://127.0.0.1:8731/preview.json':'/preview.json';
  const visible=()=>view==='game'||(view==='drawings'&&$('drawingPreview').open);
  let clip=library[0], index=0, clock=0, running=!reduced, dirty=true, pinUntil=0;
  let profile, origin, manual=false, request=null, nextSync=0, reviewSide=null;
  const pose=(f,id)=>f.hands.some(h=>sourceId(h)===id);
  const label=c=>title(c)+' · '+sides[c.side];
  const invalidate=()=>{dirty=true};
  function status(name){
    origin=name;
    const {height,angle,spacing,enabled,pixels,levels,dither}=profile;
    const detail='Height '+height+' · Angle '+angle+'° · Spacing '+spacing;
    const video=enabled?'Retro '+pixels+' px · '+levels+' levels · Dither '+dither:'Retro off';
    $('gameStatus').textContent=name+' · '+detail+' · '+video;
    $('drawingPovStatus').textContent=name+' · ↑'+height+'  '+angle+'°  ↔'+spacing;
    $('gameStatus').title=$('drawingPovStatus').title=detail+' · '+video;
  }
  function apply(data,name){
    if(data?.version!==1||!data.video||!data.hands)throw Error('Missing game profile');
    const values={...retroValues(data.video),enabled:data.video.retro!==false};
    for(const [key,[lo,hi]] of Object.entries(handRanges)){
      const n=data.hands[key]??(key==='spacing'?0:undefined);
      if(!Number.isFinite(n)||n<lo||n>hi)throw Error('Invalid hand setting');
      values[key]=n;
    }
    const changed=!profile||Object.keys(values).some(key=>profile[key]!==values[key]);
    if(changed){profile=values;invalidate()}
    if(changed||origin!==name)status(name);
  }
  async function sync(force=false){
    if(force)manual=false;
    if(manual||request)return;
    nextSync=performance.now()+900;
    if(!local){
      if(force){
        try{apply(previewData.profile,'Snapshot')}catch{}
        flash('Open the local Atelier for live sync or load TUN_Game.json');
      }
      return;
    }
    request=new AbortController();
    const timeout=setTimeout(()=>request.abort(),2500);
    try{
      const response=await fetch(endpoint,{cache:'no-store',credentials:'omit',referrerPolicy:'no-referrer',
        redirect:'error',signal:request.signal});
      if(!response.ok)throw Error('Game offline');
      const data=await response.json();
      if(!manual)apply(data,'Godot');
      if(force&&!manual)flash('Synced with Godot');
    }catch{
      if(!manual&&origin!=='Offline')status('Offline');
      nextSync=performance.now()+5000;
      if(force&&!manual)flash('Start Start-Atelier.cmd on the Desktop or load data/tuning/TUN_Game.json');
    }finally{clearTimeout(timeout);request=null}
  }
  async function loadFile(){
    const file=$('gameFile').files[0];
    $('gameFile').value='';
    if(!file)return;
    try{
      if(file.size>1000000)throw Error('File too large');
      apply(JSON.parse(await file.text()),'File');
      manual=true;
      flash('Using the file until you sync with Godot');
    }catch{flash('Choose TUN_Game.json with hand and video settings')}
  }
  function play(yes){
    running=yes;
    pinUntil=0;
    for(const b of [$('gamePlay'),$('drawingPovPlay')]){
      b.innerHTML=svg(yes?'pause':'play');
      b.title=yes?'Pause':'Play';
      b.setAttribute('aria-label',b.title);
    }
  }
  function seek(i,pause=true){
    if(pause)play(false);
    index=(i+clip.frames.length)%clip.frames.length;
    clock=clip.frames[index].time;
    invalidate();
  }
  function highlight(){
    for(const b of list.children)pressed(b,b.dataset.clip===clip.id);
    if(view==='game'){
      history.replaceState(null,'','#game/'+clip.id);
      list.querySelector('[aria-pressed=true]').scrollIntoView({block:'nearest'});
    }
    $('gameSeek').max=clip.frames.length-1;
    $('gameCanvas').setAttribute('aria-label',label(clip));
  }
  function select(c,id){
    if(view==='game')reviewSide=null;
    clip=c;
    let first=0;
    if(id){
      // Show the middle of the first matching interval, even for brief cels.
      const start=c.frames.findIndex(f=>pose(f,id));
      let stop=start;
      while(stop+1<c.frames.length&&pose(c.frames[stop+1],id))stop++;
      first=Math.max(0,Math.floor((start+stop)/2));
    }
    seek(first,false);
    pinUntil=id?performance.now()+650:0;
    highlight();
  }
  function drawing(id){
    reviewSide=id.split('-')[1];
    const choices=library.filter(c=>c.frames.some(f=>pose(f,id)));
    dropdown.replaceChildren(...choices.map(c=>new Option(label(c),c.id)));
    if(!pose(clip.frames[index],id)){
      const desired=choices.includes(clip)?clip:choices[0];
      select(desired,id);
    }
    dropdown.value=clip.id;
    invalidate();
  }
  function openDrawing(){
    const hands=clip.frames[index].hands;
    // Keep the wrist being fitted even when it is the non-casting hand.
    const side=reviewSide??(clip.side==='both'?drawingId.split('-')[1]:clip.side);
    play(false);
    enterDrawings(sourceId(hands.find(h=>h.side===side)));
  }
  function show(id){
    if(view==='flip'||view==='full')id??=active().id;
    const target=library.find(c=>c.id===id);
    if(target&&target!==clip)select(target);
    if(view==='grid')savedScroll=window.scrollY;
    setPlaying(false);
    if(view==='drawings')leaveDrawings('game');
    else if(view==='full')exitFull('game');
    else display('game');
  }
  function onDisplay(){
    if(view!=='drawings'&&view!=='game')reviewSide=null;
    panel.hidden=view!=='game';
    pressed($('gameMode'),!panel.hidden);
    if(panel.hidden){
      panel.classList.remove('focus');
      if(document.fullscreenElement===panel)document.exitFullscreen().catch(()=>{});
    }else{
      highlight();
      pinUntil=0;
    }
    if(visible()){invalidate();sync()}
  }
  function full(){
    if(document.fullscreenElement===panel)document.exitFullscreen().catch(()=>{});
    else if(panel.classList.contains('focus')||!panel.requestFullscreen)panel.classList.toggle('focus');
    else panel.requestFullscreen().catch(()=>panel.classList.add('focus'));
  }
  function keys(e){
    if(e.ctrlKey||e.metaKey)return;
    const k=e.key.toLowerCase();
    if(k==='arrowleft'||k==='arrowright')seek(index+(k==='arrowleft'?-1:1));
    else if(k==='home'||k==='end')seek(k==='home'?0:-1);
    else if(k==='arrowup'||k==='arrowdown')
      select(library[(library.indexOf(clip)+(k==='arrowup'?-1:1)+library.length)%library.length]);
    else if(k===' '){if(!e.repeat)play(!running)}
    else if(k==='f'){if(!e.repeat)full()}
    else if(k==='escape'){
      if(document.fullscreenElement===panel||panel.classList.contains('focus'))full();
      else backToGrid();
    }else return;
    e.preventDefault();
  }
  function tick(dt,robeChanged){
    if(!visible()||document.hidden)return;
    const now=performance.now();
    if(local&&!manual&&now>=nextSync)sync();
    if(running&&now>=pinUntil){
      clock=(clock+dt*Number($('gameSpeed').value))%end(clip);
      const n=indexAt(clip,clock);
      if(n!==index){index=n;invalidate()}
    }
    if(!dirty&&!robeChanged)return;
    dirty=false;
    art.paint(canvas,clip,index,{pov:true,raw:true,game:profile});
    retroRenderer.apply(canvas,true,profile);
    if(view==='drawings')small.getContext('2d').drawImage(canvas,0,0,small.width,small.height);
    $('gameSeek').value=index;
    $('gameFrame').textContent=pad(index+1)+' / '+clip.frames.length;
    $('gameFrame').title=clip.frames[index].marker||clip.frames[index].time.toFixed(3)+' s';
    $('gameDrawing').title=clip.frames[index].hands.map(h=>poseName(sourceId(h))+' '+sides[h.side]).join(' · ');
  }
  function init(){
    canvas.width=1920;canvas.height=1080;
    globalThis.invalidateGameView=invalidate;
    try{apply(previewData.profile,'Snapshot')}
    catch{apply({version:1,hands:{height:0,angle:0,spacing:0},video:{}},'Default')}
    for(const c of library){
      const b=document.createElement('button');
      b.dataset.clip=c.id;
      b.innerHTML='<span></span><small></small>';
      b.firstChild.textContent=title(c);b.lastChild.textContent=sides[c.side];
      b.onclick=()=>select(c);
      list.append(b);
    }
    $('gameMode').onclick=$('drawingPovOpen').onclick=()=>show();
    $('gamePlay').onclick=$('drawingPovPlay').onclick=canvas.onclick=small.onclick=()=>play(!running);
    $('gamePrev').onclick=()=>seek(index-1);
    $('gameNext').onclick=()=>seek(index+1);
    $('gameFull').onclick=full;
    $('gameDrawing').onclick=openDrawing;
    $('gameSeek').oninput=e=>seek(+e.target.value);
    $('gameSpeed').onchange=e=>e.target.blur();
    $('gameSync').onclick=()=>sync(true);
    $('gameLoad').onclick=()=>$('gameFile').click();
    $('gameFile').onchange=loadFile;
    $('drawingPreview').ontoggle=invalidate;
    dropdown.onchange=()=>{select(library.find(c=>c.id===dropdown.value),drawingId);dropdown.blur()};
    play(running);
    highlight();
  }
  return {init,tick,drawing,openDrawing,show,onDisplay,full,keys};
}
