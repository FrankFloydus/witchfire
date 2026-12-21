// The painter leaves uneven gutters. Use measured cuts in source pixels,
// then crop each isolated setting to the same ink threshold as gear.js.
function readJewelrySheet(source,rows,columns){
  const sheet=surface(source.width,source.height);
  const c=sheet.getContext('2d',{willReadFrequently:true});
  c.drawImage(source,0,0);
  const stamps=[];
  for(let row=0;row<rows.length-1;row++){
    const cols=Array.isArray(columns[0])?columns[row]:columns;
    if(sheet.width!==cols[cols.length-1]||sheet.height!==rows[rows.length-1])
      throw Error('Jewelry sheet size changed. Check its gutters.');
    for(let col=0;col<cols.length-1;col++){
      const box=c.getImageData(cols[col],rows[row],cols[col+1]-cols[col],rows[row+1]-rows[row]);
      let l=box.width,t=box.height,r=-1,b=-1;
      for(let y=0;y<box.height;y++)for(let x=0;x<box.width;x++){
        if(box.data[(y*box.width+x)*4+3]<40)continue;
        l=Math.min(l,x);r=Math.max(r,x);t=Math.min(t,y);b=Math.max(b,y);
      }
      if(r<=l||b<=t)throw Error(`Missing jewel in row ${row+1}, column ${col+1}`);
      const tile=surface(r-l+1,b-t+1);
      tile.getContext('2d').putImageData(box,-l,-t);
      stamps.push(tile);
    }
  }
  return stamps;
}

// Append these sixteen cells to the original nine in row-major order.
function readExtraSettings(source,cuff){
  const rows=cuff?[0,308,602,918,1254]:[0,309,613,918,1254];
  return readJewelrySheet(source,rows,[0,326,628,940,1254]);
}
