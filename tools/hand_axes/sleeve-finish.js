// Metadata requests need the same padded coordinates as the renderer, even
// for garments which have never been opened. A sheet cell is one third scale.
function sleeveFrame(style,w,h) {
  const diagonal=style==='ragged'||style==='vespers', scale=w/1254;
  const pad=diagonal?116:Math.round(80*scale);
  return {width:w+pad+(diagonal?60:pad),height:h+(diagonal?192:Math.round(600*scale)),
    offsetX:-pad,offsetY:0};
}

// Complete the cloth once, after isolation and dye. Apply the returned
// translation *inside* the garment's local matrix, including on the right.
// The registered throat and the hand are never resampled with the train.
function finishSleeve(sourceCanvas, style, right, roll=0) {
  const violet=style==='ragged', diagonal=violet || style==='vespers';
  const {width:w,height:h}=sourceCanvas;
  const {width,height,offsetX}=sleeveFrame(style,w,h);
  const pad=-offsetX, scale=w/1254;
  const image=surface(width,height);
  const c=image.getContext('2d',{willReadFrequently:true});
  const start=violet?239:diagonal?252:Math.floor(h*.69);
  const cut=diagonal?(violet?284:287):h-Math.ceil(7*scale);
  c.drawImage(sourceCanvas,0,0,w,start,pad,0,w,start);

  // Violet's upper flap ends at the *internal* crop x=12. Carry its rim
  // down the torn point independently, keeping the open notch beneath it.
  if(violet) {
    for(let i=1;i<=38;i++) {
      const t=i/39;
      const top=174+23*t+22*t*t+Math.sin(i*.7)*.4;
      const depth=39*(1-t)*(1+.4*t);
      c.drawImage(sourceCanvas,18+i*.34,177,1,30,pad+12-i,top,1,depth);
    }
  }

  // Follow the diverging axes of the folds. Continue only the cropped
  // tails, with progressively shorter brush samples away from the seam.
  // The extra reach is also needed by the enlarged Wrists aperture.
  for(let y=start;y<image.height;y++) {
    const tail=cut-start;
    const row=start+tail*Math.tanh((y-start)/tail);
    const d=y-row;
    const crease=Math.sin(y*.071)+.44*Math.sin(y*.18)+.21*Math.sin(y*.46);
    let left, end;
    if(diagonal) {
      const edge=violet?12:0;
      left=edge-(y-start)*.97/(1+.005*(y-start))+crease;
      end=w+(violet ? .65 : .44)*d;
      // Separate the two falls so the central stitch stays aligned.
      const fold=violet?148:125;
      const join=pad+fold-(violet ? .23 : .47)*d;
      c.drawImage(sourceCanvas,edge,row,fold-edge,1,pad+left,y,join-pad-left+1,1);
      c.drawImage(sourceCanvas,fold,row,w-fold,1,join,y,pad+end-join,1);
    }else{
      // The lower corners on the broad patterns originally meet the square
      // crop. Flare before that contact, then let the outer pleat fall back.
      const turn=smooth(start,cut,y);
      left=scale*((-59+crease*3)*turn+380*smooth(50,670,(y-cut)/scale));
      end=w+scale*((59-crease*3)*turn-85*smooth(0,600,(y-cut)/scale));
      c.drawImage(sourceCanvas,0,row,w,1,pad+left,y,end-left,1);
    }
  }

  const frame=c.getImageData(0,0,image.width,image.height);
  rollSleeve(frame,roll,diagonal);
  const pixels=frame.data;
  // Only the outward-facing fibers catch light. The right-hand transform
  // mirrors the *fabric*, so the lit edge remains on the source's left.
  const tint=right?[219,123,249]:[118,237,182];
  const thickness=diagonal?1.9:8*scale;
  const nearStep=4*(Math.round(2*scale)*image.width+Math.round(3*scale));
  const farStep=4*(Math.round(6*scale)*image.width+Math.round(7*scale));
  for(let y=diagonal?174:0;y<image.height;y++){
    const row=y*image.width*4;
    let x=0;
    while(x<image.width*.5 && pixels[row+x*4+3]<106)x++;
    if(x>=image.width*.5 || (diagonal && y<start && (!violet || x>=pad+12)))continue;
    const intensity=.8+.12*Math.cos(y*.11)+.07*Math.sin(y*.32);
    const reach=diagonal?thickness*1.6:Math.min(144*scale,image.width*.49-x);
    for(let j=0;j<reach;j++){
      const i=row+4*(x+j);
      if(!pixels[i+3])continue;
      let exposure=1-smooth(0,thickness*1.6,j);
      if(!diagonal && y>=Math.round(6*scale)) {
        // A diagonal sample catches the tops of torn points even when
        // the silhouette runs almost horizontally in the source.
        const near=pixels[i-nearStep+3];
        const far=pixels[i-farStep+3];
        const edge=1-(near+far)/510;
        exposure=Math.max(exposure,edge*(1-smooth(26,144,j/scale)));
      }
      if(!exposure)continue;
      const value=(pixels[i]+2*pixels[i+1]+pixels[i+2])/4;
      const light=intensity*(.68+Math.min(.32,value/235))*exposure;
      for(let k=0;k<3;k++)pixels[i+k]+=light*(tint[k]-pixels[i+k]);
    }
  }
  c.putImageData(frame,0,0);
  return {image,offsetX:-pad,offsetY:0};
}
