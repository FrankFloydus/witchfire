// The canvas is sized by CSS. Keep the viewport and line widths in CSS
// pixels, applying display density only at the 2D context boundary.
function makeTracing(canvas, onCommit, onZoom) {
  const ctx = canvas.getContext('2d');
  const colors = {index:'#61e7d4', middle:'#ffca69', thumb:'#ef96d9'};
  const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
  const round = v => Math.round(v * 100) / 100;
  const minZoom = .1, maxZoom = 8;
  let pair = [], width = 0, height = 0;
  let finger = 'index', lines = true, pan = false, drag = null;
  let w = 0, h = 0, x = 0, y = 0, scale = 1, zoom = 1;

  function local(event) {
    const rect = canvas.getBoundingClientRect();
    return [event.clientX - rect.left, event.clientY - rect.top];
  }
  // Both panels share the camera. Only the horizontal origin changes.
  function project(id,[u,v]) {
    return [x + (pair.indexOf(id)*width+u)*scale, y + v*scale];
  }
  function nativePoint(id,[u,v]) {
    const [ox,oy]=project(id,[0,0]);
    return [(u-ox)/scale,(v-oy)/scale];
  }
  function endpoint(id,pos) {
    const [u,v]=nativePoint(id,pos);
    return [round(clamp(u,0,width)),round(clamp(v,0,height))];
  }

  function segment(id,{from,to}, color) {
    const a = project(id,from), b = project(id,to);
    ctx.lineCap = 'round';
    for (const outline of [true,false]) {
      ctx.strokeStyle = ctx.fillStyle = outline ? '#120e1be6' : color;
      ctx.lineWidth = outline ? 5 : 2.5;
      ctx.beginPath();
      ctx.moveTo(...a);
      ctx.lineTo(...b);
      ctx.stroke();
      for (const p of [a,b]) {
        ctx.beginPath();
        ctx.arc(...p, (p === a ? 4 : 2.5) + (outline ? 1.3 : 0), 0, 2*Math.PI);
        ctx.fill();
      }
    }
  }

  function draw() {
    if (!w || !h) return;
    if (retro.enabled) {
      ctx.fillStyle = '#211e28';
      ctx.fillRect(0,0,w,h);
    } else ctx.clearRect(0,0,w,h);
    if (!pair.length) return;
    for (const id of pair) {
      ctx.save();
      ctx.translate(...project(id,[0,0]));
      ctx.scale(scale,scale);
      ctx.drawImage(art.source(id),0,0);
      gear.draw(ctx,id);
      ctx.restore();
    }
    retroRenderer.apply(canvas);
    if (lines && !editingGear) for (const id of pair) {
      const {axes}=model.getDrawing(id);
      for (const name of Object.keys(colors)) {
        const axis = axes[name];
        if (axis?.from && !(drag?.target===id && drag.name===name)) segment(id,axis,colors[name]);
      }
    }
    if (drag?.line) segment(drag.target, drag.line, colors[drag.name]);
  }

  function move(dx,dy) {
    // Let the outer wrist and sleeve move to the centre at any zoom.
    const limit = (v, frame, size) => {
      const margin = Math.min(frame,size)/2;
      return clamp(v,margin-size,frame-margin);
    };
    x = limit(dx,w,2*width*scale);
    y = limit(dy,h,height*scale);
    draw();
  }
  function magnify(factor, cx = w/2, cy = h/2) {
    if (!pair.length || drag || !w || !h) return;
    const next = clamp(zoom*factor, minZoom, maxZoom);
    if (next === zoom) return;
    const ratio = next/zoom;
    zoom = next;
    scale *= ratio;
    move(cx - (cx-x)*ratio, cy - (cy-y)*ratio);
    onZoom(zoom,minZoom,maxZoom);
  }

  function cursor() {
    canvas.style.cursor = drag?.pan || drag?.item ? 'grabbing' : (pan || editingGear) && !drag ? 'grab' : 'crosshair';
  }
  function cancel() {
    const previous = drag;
    drag = null;
    if (previous && canvas.hasPointerCapture(previous.id)) canvas.releasePointerCapture(previous.id);
    cursor();
    if (previous?.line) draw();
  }
  function resize(center=false) {
    cancel();
    const rect = canvas.getBoundingClientRect();
    if (!rect.width || !rect.height) return;
    const u = (w/2-x)/scale, v = (h/2-y)/scale;
    w = rect.width;
    h = rect.height;
    const dpr = window.devicePixelRatio || 1;
    canvas.width = Math.max(1, Math.round(w*dpr));
    canvas.height = Math.max(1, Math.round(h*dpr));
    ctx.setTransform(canvas.width/w, 0, 0, canvas.height/h, 0, 0);
    if (!pair.length) return draw();
    scale = zoom * Math.min(w/(2*width), h/height);
    move(w/2-(center?width:u)*scale, h/2-(center?height/2:v)*scale);
  }
  function fit() {
    zoom = 1;
    resize(true);
    onZoom(zoom,minZoom,maxZoom);
  }

  canvas.style.touchAction = 'none';
  canvas.addEventListener('pointerdown', event => {
    if (!pair.length || drag || (event.button !== 0 && event.button !== 1)) return;
    const [u,v] = local(event);
    const target=pair[u < x+width*scale ? 0 : 1];
    const pos=nativePoint(target,[u,v]);
    const inside=pos[0]>=0 && pos[0]<=width && pos[1]>=0 && pos[1]<=height;
    const editing=!pan && event.button===0;
    // Cloth can extend beyond the painted PNG. Never clamp a gear hit to
    // the frame edge, and keep the original wrist throughout a drag.
    const hit=editing && pickGear(pos,target);
    if(hit && (editingGear || !inside)){
      if(target!==drawingId)selectDrawing(target);
      if(!editingGear)gearMode(true);
      choosePiece(hit);
      usePoseFit();
      drag={id:event.pointerId, item:hit, start:[u,v], base:effectiveFit(target,piece)};
    }else if (!editing || editingGear || !inside) {
      drag = {id:event.pointerId, pan:true, ox:u-x, oy:v-y, start:[u,v], target:editing&&inside?target:null};
    } else {
      if(target!==drawingId)selectDrawing(target);
      const from = endpoint(target,[u,v]);
      drag = {id:event.pointerId, target, hit, name:finger, line:{from,to:from}};
    }
    event.preventDefault();
    canvas.setPointerCapture(event.pointerId);
    cursor();
    draw();
  });
  canvas.addEventListener('pointermove', event => {
    if (event.pointerId !== drag?.id) return;
    const pos = local(event);
    if(drag.item){
      const du=pos[0]-drag.start[0], dv=pos[1]-drag.start[1];
      // A click must not record a fit from subpixel pointer jitter when zoomed out.
      if(!drag.moved && Math.hypot(du,dv)<2)return;
      drag.moved=true;
      const dx=clamp(Math.round(drag.base.dx+du/scale),-1024,1024);
      const dy=clamp(Math.round(drag.base.dy+dv/scale),-1024,1024);
      savePiece({fit:{...drag.base,dx,dy}});
      return;
    }
    if (drag.pan) return move(pos[0]-drag.ox, pos[1]-drag.oy);
    drag.line.to = endpoint(drag.target,pos);
    draw();
  });
  canvas.addEventListener('pointerup', event => {
    if (event.pointerId !== drag?.id) return;
    if(drag.item){cancel();return}
    const {target,name,line,hit,ox,oy,start} = drag;
    const pos = local(event);
    cancel();
    if (!line) {
      if(target && Math.hypot(pos[0]-start[0],pos[1]-start[1])<4 && target!==drawingId)selectDrawing(target);
      return move(pos[0]-ox, pos[1]-oy);
    }
    const from = line.from, to = endpoint(target,pos);
    if (Math.hypot(to[0]-from[0], to[1]-from[1])*scale >= 4) onCommit(name, {from,to});
    else if(hit){
      // A tap selects equipment. A stroke on the very same pixels traces the finger.
      gearMode(true);
      choosePiece(hit);
    }
  });
  for (const type of ['pointercancel','lostpointercapture']) {
    canvas.addEventListener(type, event => {
      if (event.pointerId === drag?.id) cancel();
    });
  }
  canvas.addEventListener('wheel', event => {
    event.preventDefault();
    const units = event.deltaMode === 1 ? 16 : event.deltaMode === 2 ? h : 1;
    magnify(Math.exp(-clamp(event.deltaY*units, -150, 150)*.002), ...local(event));
  }, {passive:false});

  return {
    redraw:draw,
    setPair(left,right) {
      cancel();
      const first=!pair.length;
      pair=[left,right];
      [width,height]=drawingSizes[left];
      if(first)fit();
    },
    setFinger(name) { if (name !== finger) cancel(); finger = name; },
    setLines(visible) { lines = visible; draw(); },
    setPan(enabled) { pan = enabled; cursor(); },
    project, magnify, fit, resize, cancel
  };
}
