// Transfer the adjustment relative to the finger, keeping each painting's
// original perspective and any traced axis. Never reflect a same-hand fit.
function propagationPlan(scope){
  if(!fingers.includes(piece)||!['rings','ring','finger'].includes(scope))return [];
  const source=drawingId,slot=piece,ring=currentDesign();
  const drawings=scope==='finger'?[source]:liveIds.filter(id=>id.endsWith('-'+handSide()));
  const models=scope==='ring'?[ring]:lootCatalog.rings.map(r=>r.id);
  const a=fitting(source,slot,false,gearDefaults),placed=fitting(source,slot);
  const adjusted=currentPiece().fit||model.getGear(source,slot).fit||model.getModelFit(ring);
  const rows=[];
  for(const id of drawings){
    const b=fitting(id,slot,false,gearDefaults);
    const theta=(b.angle-a.angle)*deg, k=b.radius/a.radius;
    const x=placed.x-a.x,y=placed.y-a.y;
    const local={
      dx:k*(Math.cos(theta)*x-Math.sin(theta)*y),
      dy:k*(Math.sin(theta)*x+Math.cos(theta)*y),
      angle:placed.angle-a.angle,roll:placed.roll-a.roll,
      tilt:placed.tilt-a.tilt,scale:placed.radius/a.radius
    };
    for(const design of models){
      if(id===source&&design===ring)continue;
      const key=slot+'@'+design,shared=model.getModelFit(design);
      const g=shared||gearDefaults;
      // Only local records change. Invert the destination's global fit once.
      const fit={dx:local.dx-g.dx,dy:local.dy-g.dy,angle:local.angle-g.angle,
        roll:local.roll-g.roll,tilt:local.tilt-g.tilt,scale:local.scale/g.scale};
      for(const field of ['angle','roll'])if(Math.abs(fit[field])>360)
        fit[field]-=360*Math.round(fit[field]/360);
      for(const field in fit)fit[field]=Number(fit[field].toFixed(6));
      const visible=!placed.hidden&&!b.hidden;
      rows.push(placementEntry({source,id,slot,design,key,shared,fit:visible?fit:null,adjusted}));
    }
  }
  return rows;
}

// The dropdown only changes the preview. Commit always uses the complete
// plan, including models that aren't equipped on the hand at the moment.
function propagationPoses(rows,selected){
  const poses=new Map();
  for(const row of rows){
    if(!poses.has(row.id))poses.set(row.id,{ready:0,kept:0});
    const group=poses.get(row.id);
    if(row.apply)group.ready++;
    else if(!row.skip)group.kept++;
  }
  const options=[];
  for(const [id,{ready,kept}] of poses){
    const summary=ready+' ready'+(kept?' · '+kept+' protected':'');
    options.push(new Option(poseName(id)+' · '+summary,id));
  }
  const field=$('propagatePose');
  field.replaceChildren(...options);
  field.value=selected;
}
