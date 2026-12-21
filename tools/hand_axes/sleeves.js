// Optional cloth sits between the unmodified illustration and the metal cuff.
// The registered Left Rest tiles include skin. Trace the visible stitches in
// their 320 x 290 ARM window (atlas y = 200) rather than replacing the wrist.
function makeSleeves() {
  const wide=makeWideCloth();
  const hems = {
    ragged: [[0,89],[120,90],[142,94],[156,94],[169,89],[151,111],
      [184,96],[181,103],[207,85],[215,86],[209,104],[216,115],
      [222,123],[223,115],[230,130],[237,126],[320,126]],
    vespers: [[0,77],[152,80],[157,81],[163,89],[165,101],[180,94],
      [199,86],[208,82],[210,97],[213,116],[224,111],[232,110],
      [239,112],[243,116],[256,112],[320,112]]
  };
  const sources = {}, cloth = new Map();

  function isolate(image, style, right) {
    const tile = surface(image.width, image.height);
    const ctx = tile.getContext('2d',{willReadFrequently:true});
    ctx.beginPath();
    for (const p of hems[style]) ctx.lineTo(...p);
    ctx.lineTo(tile.width,tile.height);
    ctx.lineTo(0,tile.height);
    ctx.clip();
    ctx.drawImage(image,0,0);
    const original = ctx.getImageData(0,0,tile.width,tile.height);
    dyeFabric(tile,style,wide.dye());
    const pixels = ctx.getImageData(0,0,tile.width,tile.height);
    const data = pixels.data;
    for (let i=0; i<data.length; i+=4) {
      // Check the original edge. A green dye is not a painted reflection.
      const r=original.data[i], g=original.data[i+1], b=original.data[i+2];
      // Remove the atlas matte without changing the interleaved fabric folds.
      data[i+3] = 255 * smooth(.18,.92,data[i+3]/255);
      if (right && g>r && g>b) {
        data[i] = b;
        data[i+1] = r;
        data[i+2] = g;
      }
    }
    ctx.putImageData(pixels,0,0);
    return tile;
  }

  async function load() {
    await Promise.all([wide.load(),...Object.keys(hems).map(async style => {
      const image = new Image();
      image.src = robeSources[style];
      await image.decode();
      sources[style] = image;
    })]);
  }

  function setDye(...args) {
    wide.setDye(...args);
    cloth.clear();
  }

  function classic(style,right,roll=0) {
    const key=style+right+":"+roll;
    if(!cloth.has(key))cloth.set(key,finishSleeve(isolate(sources[style],style,right),style,right,roll));
    if(cloth.size>12)cloth.delete(cloth.keys().next().value);
    return cloth.get(key).image;
  }

  function thumbnail(style) {
    if(!hems[style])return wide.thumbnail(style);
    const tile=surface(246,222);
    tile.getContext('2d').drawImage(classic(style,false),85,73,338,267,0,14,246,194);
    return tile;
  }

  // The sleeve is the reference for adjusting the cuff. It stays put during edits.
  function placement(id,style,metadataOnly=false,fit=fitting(id,style)) {
    if(!hems[style])return wide.placement(id,style,metadataOnly,fit);
    const {x,y,angle,radius,roll} = fit;
    const right = id.endsWith('-right');
    const m = new DOMMatrix().translateSelf(x,y).rotateSelf(angle+90)
      .scaleSelf((right?-1:1)*radius/38*(fit.scaleX??1),radius/38*(fit.scaleY??1));
    // The tattered collar sits deeper than the gold points. Carry its last
    // fold past the longest forearm (Rest and the two Snap poses).
    if (style==='ragged') {
      // The new wrist pivots expose more forearm in Invocation. Extend only the hem.
      m.scaleSelf(1,1.40).translateSelf(.5,-19);
    } else {
      m.translateSelf(-2.5,-9);
    }
    m.rotateSelf(-.56*180/Math.PI).translateSelf(-193,-88);
    const {offsetX,offsetY,width,height}=sleeveFrame(style,320,290);
    const image=metadataOnly?null:classic(style,right,roll);
    m.translateSelf(offsetX,offsetY);
    return {image,width,height,matrix:[m.a,m.b,m.c,m.d,m.e,m.f]};
  }

  function draw(ctx,id,style) {
    const {image,matrix}=placement(id,style);
    ctx.save();
    ctx.transform(...matrix);
    ctx.drawImage(image,0,0);
    ctx.restore();
  }

  return {load,draw,placement,thumbnail,setDye,dye:wide.dye};
}
