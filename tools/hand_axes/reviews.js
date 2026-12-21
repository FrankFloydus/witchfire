// Embedded as a classic script in the offline Hand Atelier. Only annotations and
// their registration metadata leave this page, never the pictures or rig data.
function createReviews(clips, version, storage, drawingSizes = {}, revision = null) {
  const schema = 'the-hollow-choir/animation-reviews-v1';
  const empty = {verdict:'pending', note:'', updatedAt:null};
  const noAxes = {index:null, middle:null, thumb:null};
  const fingers = Object.keys(noAxes);
  // The unqualified jewelry slots are the original shared adjustments.
  // A new design starts blank even if its finger already has a fitted ring.
  const slots = new Set([...fingers, 'cuff']);
  const modelIds = new Set(), modelFits = new Map();
  const robeIds = new Set(), modelCuffLayers = new Map(), cuffLayers = new Map();
  const cuffIds = new Set(), modelCuffPairs = new Map(), cuffPairs = new Map();
  const equipment = typeof lootCatalog === 'undefined' ? {
    rings:[], cuffs:[], robes:['ragged','vespers','raven','shroud','choir','moth','pelt','ossuary','orrery'].map(id=>({id}))
  } : lootCatalog;
  for (const {id} of equipment.rings) {
    modelIds.add(id);
    for (const finger of fingers) slots.add(finger + '@' + id);
  }
  for (const {id} of equipment.cuffs) {
    modelIds.add(id);
    cuffIds.add(id);
    slots.add('cuff@' + id);
  }
  for (const {id} of equipment.robes) {
    modelIds.add(id);
    robeIds.add(id);
    slots.add(id);
  }
  const fitLimits = {dx:1024, dy:1024, angle:360, roll:360, tilt:180, scale:3};
  const sleeveAxes = ['scaleX','scaleY'];
  const packedFields = ['dx','dy','angle','roll','tilt','scale'];
  const sleeveFields = [...packedFields,...sleeveAxes];
  const catalog = new Map();
  const drawings = new Map(), drawingReviews = new Map(), gearReviews = new Map();
  const object = value => value !== null && typeof value === 'object' && !Array.isArray(value);
  const marked = entry => entry.verdict !== 'pending' || entry.note.trim().length > 0 ||
    entry.fit != null || (entry.axes && fingers.some(f => entry.axes[f] !== null));
  let stored = false;

  if (!(typeof version === 'string' && version.trim()) && !Number.isFinite(version))
    throw Error('A review version is required.');
  const changedSinceBase = new Set(revision?.replaced || []);
  const repainted = new Set(revision?.repainted || []);
  for (const clip of clips) {
    if (!clip.id || typeof clip.id !== 'string' || catalog.has(clip.id) || !Array.isArray(clip.frames))
      throw Error('Every animation must have a unique ID and a frame list.');
    // The animation and its first frame have separate keys, even for index 0.
    catalog.set(clip.id, {clip, entries:new Map()});
    // The same painting may appear repeatedly at different transforms.
    for (const frame of clip.frames) {
      for (const {pose,side} of frame.hands) {
        if (typeof pose !== 'string' || !pose || !['left','right'].includes(side))
          throw Error('Each drawing needs a pose and a hand side.');
        const id = pose + '-' + side;
        if (!drawings.has(id)) {
          drawings.set(id, {id,pose,side});
          gearReviews.set(id, new Map());
          cuffLayers.set(id, new Map());
          cuffPairs.set(id, new Map());
        }
      }
    }
  }

  // All three earlier Invocations used the same 55 sample times and the
  // Grasp Reach transition. Validate each note against its source release.
  function priorInvocation(clip, source) {
    if (clip.frames.length !== 55) throw Error('Unexpected Invocation frame count.');
    const dip = source === revision.replacedInvocation ? [4,'Cup','palm_closing'] : [4,'Dip','turn_palm'];
    const lift = source === revision.retiredSpread ? [
      [6,'Lift','turn_palm'], [2,'Lift','palm_spread'], [5,'Spread','palm_spread'],
      [2,'Recoil','palm_spread'], [3,'Recoil','turn_palm']
    ] : [[8,'Lift','turn_palm'], [5,'Spread','turn_palm'], [5,'Recoil','turn_palm']];
    const frames = [];
    let previousPhase = '';
    for (const [count,phase,pose] of [
      [3,'','rest'], [2,'Turn','grasp_reach'], [2,'Turn','turn_edge'],
      [5,'Scoop','turn_palm'], dip, [2,'Invoke','turn_palm'], ...lift,
      [9,'Recover','turn_palm'], [2,'Recover','turn_edge'], [2,'Recover','grasp_reach'],
      [6,'Recover','rest']
    ]) {
      const name = pose.replaceAll('_',' ').replace(/\b\w/g,c=>c.toUpperCase());
      const title = !phase || (phase === 'Spread' && pose === 'palm_spread') ? name : phase + ' · ' + name;
      const marker = phase === previousPhase ? '' : phase;
      previousPhase = phase;
      for (let i=0; i<count; i++)
        frames.push({...clip.frames[frames.length], title, marker:i ? '' : marker, hands:[{side:clip.side,pose}]});
    }
    return frames;
  }

  // The packager verifies the old timelines and lists them newest first.
  // Never infer an older file's permitted IDs from the file itself.
  const history = new Map();
  function registerTimeline(source, ids) {
    if (!source.trim() || source === version || !Array.isArray(ids) || !ids.length ||
        ids.some(id => !catalog.has(id)) || new Set(ids).size !== ids.length)
      throw Error('Invalid compatible animation timeline.');
    const poses = new Set(), replaced = new Map();
    const previousInvocation = [revision.previousInvocation, revision.retiredSpread,
                                revision.replacedInvocation].includes(source);
    for (const id of ids) {
      const {clip} = catalog.get(id);
      if (previousInvocation && id === 'invocation-' + clip.side)
        replaced.set(id, priorInvocation(clip, source));
      // The first Ward release used Push throughout Raise, Ward, Hold and
      // Lower. Keep the notes, validating every title against that version.
      if (source === revision.previousWard && id === 'ward-' + clip.side) {
        let phase = '';
        replaced.set(id, clip.frames.map(frame => {
          if (frame.marker) phase = frame.marker;
          const pose = phase && phase !== 'Recover' ? 'Push' : 'Rest';
          return {...frame, title:phase ? phase + ' · ' + pose : pose,
            hands:[{side:clip.side,pose:pose.toLowerCase()}]};
        }));
      }
      for (const frame of replaced.get(id) || clip.frames)
        for (const {pose,side} of frame.hands) poses.add(pose + '-' + side);
    }
    history.set(source, {ids:new Set(ids), poses, replaced});
  }
  if (revision?.compatibleTimelines !== undefined) {
    if (!object(revision.compatibleTimelines)) throw Error('Invalid compatible animation timelines.');
    for (const [source,ids] of Object.entries(revision.compatibleTimelines)) registerTimeline(source,ids);
  } else if (typeof revision?.previousVersion === 'string' && revision.previousVersion.trim() &&
             revision.previousVersion !== version) {
    // The original previousVersion-only contract described the 16-clip library.
    registerTimeline(revision.previousVersion,
      [...catalog.keys()].filter(id => !/^(single|invocation|snap|ward)-(left|right)$/.test(id)));
  }
  const sharedFits = [revision?.previousPaint, revision?.fittedCollection, revision?.firstLoot, revision?.fourWide, revision?.twoRobes, revision?.firstWardrobe, revision?.priorSettings];
  const candidates = [version, ...history.keys()].flatMap(source => {
    const base = schema + '/' + JSON.stringify(source);
    const keys = [revision?.id, ...sharedFits, revision?.approvedTurn, revision?.previous]
      .filter(Boolean).map(id => base + '/' + id);
    return [...keys,base].map(key => ({key,source}));
  });
  const key = candidates[0].key;
  const fitHistoryLimit = 12;
  let fitHistory = [], savedText = null;

  function lookup(id, index) {
    const row = catalog.get(id);
    if (!row) throw Error('Unknown animation.');
    if (index !== null && !(Number.isInteger(index) && index >= 0 && index < row.clip.frames.length))
      throw Error('Invalid frame index for ' + row.clip.title + '.');
    return row;
  }

  function get(id, index = null) {
    return {...(lookup(id, index).entries.get(index) || empty)};
  }

  // Continuous native PNG coordinates. Clone both endpoints at the API boundary
  // so drawing, undo and export never share mutable lines with the model.
  function readAxes(id, axes, registered = true) {
    if (!object(axes) || Object.keys(axes).length !== fingers.length)
      throw Error('Expected three finger axes for ' + id + '.');
    const size = registered && drawingSizes[id];
    if (registered && size !== undefined && (!Array.isArray(size) || size.length !== 2 ||
        !size.every(v => Number.isFinite(v) && v > 0)))
      throw Error('Invalid image dimensions for ' + id + '.');
    const point = p => Array.isArray(p) && p.length === 2 &&
      Number.isFinite(p[0]) && Number.isFinite(p[1]) && p[0] >= 0 && p[1] >= 0 &&
      (!size || (p[0] <= size[0] && p[1] <= size[1]));
    const result = {};
    for (const finger of fingers) {
      const line = axes[finger];
      if (line === null || line === 'occluded') result[finger] = line;
      else if (object(line) && point(line.from) && point(line.to) &&
          (line.from[0] !== line.to[0] || line.from[1] !== line.to[1]))
        result[finger] = {from:[...line.from], to:[...line.to]};
      else throw Error('Invalid ' + finger + ' axis for ' + id + '.');
    }
    return result;
  }

  function getDrawing(id) {
    if (!drawings.has(id)) throw Error('Unknown hand drawing.');
    const review = drawingReviews.get(id) || empty;
    return {...review, axes:readAxes(id, review.axes || noAxes)};
  }

  function setDrawing(id, patch) {
    if (!drawings.has(id)) throw Error('Unknown hand drawing.');
    edit(drawingReviews, id, patch, 'axes');
  }

  function gearSlots(id, slot) {
    if (!gearReviews.has(id)) throw Error('Unknown hand drawing.');
    if (!slots.has(slot)) throw Error('Unknown gear slot.');
    return gearReviews.get(id);
  }

  function getGear(id, slot) {
    const entry = gearSlots(id, slot).get(slot) || empty;
    return {...entry, fit:entry.fit ? {...entry.fit} : null};
  }

  function setGear(id, slot, patch) {
    edit(gearSlots(id, slot), slot, patch, 'fit', id);
  }

  function checkModel(id) {
    if (!modelIds.has(id)) throw Error('Unknown gear model.');
  }

  function getModelFit(id) {
    checkModel(id);
    return modelFits.has(id) ? {...modelFits.get(id)} : null;
  }

  function setModelFit(id, fit) {
    checkModel(id);
    if (fit === null) modelFits.delete(id);
    else modelFits.set(id, readFit(fit, id));
    persist();
  }

  // Null drawing means All poses. Null value removes this one override,
  // exposing the inherited order. Keep explicit +1 to override a shared -1.
  function layerMap(id, robe, pair = false) {
    if (!robeIds.has(robe)) throw Error('Unknown robe.');
    if (id === null) return pair ? modelCuffPairs : modelCuffLayers;
    if (!cuffLayers.has(id)) throw Error('Unknown hand drawing.');
    return (pair ? cuffPairs : cuffLayers).get(id);
  }

  function getCuffLayer(id, robe) {
    return layerMap(id, robe).get(robe) ?? null;
  }

  function readLayer(robe, value) {
    if (!robeIds.has(robe) || (value !== 1 && value !== -1)) throw Error('Invalid cuff layer.');
    return value;
  }

  function setLayer(layers, robe, key, value) {
    if (value === null) layers.delete(key);
    else layers.set(key, readLayer(robe, value));
    persist();
  }

  function setCuffLayer(id, robe, value) {
    setLayer(layerMap(id, robe), robe, robe, value);
  }

  // An override for one bracelet never replaces the robe's default.
  function pairKey(robe, cuff) {
    if (!cuffIds.has(cuff)) throw Error('Unknown cuff.');
    return robe + '@' + cuff;
  }

  function getCuffPair(id, robe, cuff) {
    return layerMap(id, robe, true).get(pairKey(robe, cuff)) ?? null;
  }

  function setCuffPair(id, robe, cuff, value) {
    setLayer(layerMap(id, robe, true), robe, pairKey(robe, cuff), value);
  }

  // Offsets are in native pixels. All angles use degrees.
  function readFit(fit, slot) {
    if (fit === null) return null;
    const robe = robeIds.has(slot);
    const fields = robe ? sleeveFields : packedFields;
    if (!object(fit) || Object.keys(fit).some(field => !fields.includes(field)))
      throw Error('Unexpected gear fit values.');
    const result = {};
    for (const [field, max] of Object.entries(fitLimits)) {
      const min = field === 'scale' ? .25 : -max;
      if (!Object.hasOwn(fit, field) || !Number.isFinite(fit[field]) ||
          fit[field] < min || fit[field] > max) throw Error('Invalid gear fit for ' + field + '.');
      result[field] = fit[field];
    }
    // Absent width and height multipliers mean 1. Keep neutral sleeves
    // identical to older six-value reviews and never widen a jewelry fit.
    if (robe) for (const axis of sleeveAxes) {
      if (!Object.hasOwn(fit, axis)) continue;
      const value = fit[axis];
      if (!Number.isFinite(value) || value < .5 || value > 2)
        throw Error('Invalid gear fit for ' + axis + '.');
      if (value !== 1) result[axis] = value;
    }
    return result;
  }

  function checkReview(review, axes, fit) {
    if (!['pending','accept','fix'].includes(review.verdict) || typeof review.note !== 'string')
      throw Error('Invalid verdict or note.');
    const {verdict,note,updatedAt:stamp} = review;
    const value = {verdict, note, updatedAt:stamp};
    if (axes) value.axes = axes;
    if (fit !== undefined) value.fit = fit;
    if (marked(value) ? typeof stamp !== 'string' || !Number.isFinite(Date.parse(stamp)) ||
        new Date(stamp).toISOString() !== stamp : stamp !== null)
      throw Error('Invalid review timestamp.');
    return value;
  }

  function set(id, index, patch) {
    edit(lookup(id, index).entries, index, patch);
  }

  function edit(entries, index, patch, extra, drawingId) {
    if (!object(patch) || Object.keys(patch).some(k => k !== 'verdict' && k !== 'note' &&
        k !== extra)) throw Error('Invalid review edit.');
    const prior = entries.get(index) || empty;
    const value = {...prior, ...patch};
    if (typeof value.note !== 'string') throw Error('Invalid note.');
    if (extra === 'axes') value.axes = readAxes(index, 'axes' in value ? value.axes : noAxes);
    if (extra === 'fit') value.fit = readFit('fit' in value ? value.fit : null, index);
    value.updatedAt = marked(value) ? new Date().toISOString() : null;
    const review = checkReview(value, value.axes, value.fit);
    if (marked(review)) entries.set(index, review);
    else entries.delete(index);
    // A later hand fit owns this slot, even if a slider eventually returns
    // to the same value. New notes and votes don't lock the geometry.
    if (drawingId && 'fit' in patch) {
      for (const group of fitHistory) for (const row of group.rows) {
        if (row.id !== drawingId || row.slot !== index || row.manual) continue;
        row.manual = true;
        group.packed = null;
      }
    }
    persist();
  }

  function sameFit(a, b) {
    return a === b || (a && b && sleeveFields.every(field => a[field] === b[field]));
  }

  function fitGroup(action, changes, restoring = false) {
    if (!Array.isArray(changes)) throw Error('Expected a list of gear positions.');
    const seen = new Set(), rows = [];
    for (const change of changes) {
      if (!object(change)) throw Error('Invalid gear position.');
      const {id, slot} = change;
      const slotsForHand = gearSlots(id, slot);
      if (fingers.includes(slot) || slot === 'cuff') throw Error('Choose a specific gear model.');
      const target = id + '/' + slot;
      if (seen.has(target)) throw Error('Duplicate fit target ' + target + '.');
      seen.add(target);
      const fit = readFit(change.fit, slot), before = readFit(change.before, slot);
      if (!fit) throw Error('A target needs a position.');
      if (!restoring && !sameFit(before, slotsForHand.get(slot)?.fit ?? null))
        throw Error('Position changed for ' + target + '. Refresh the preview.');
      if (sameFit(before, fit)) continue;
      const row = {id,slot,before,fit};
      if (restoring && change.manual) row.manual = true;
      rows.push(row);
    }
    return {action,rows};
  }

  // Keep the original mirror arrays intact. A propagation can touch 1,200
  // slots. Store each distinct transform once and reuse it across targets.
  function packGroup(group) {
    if (group.action === 'mirror') return group.rows;
    if (group.packed) return group.packed;
    const fits = [], refs = new Map();
    function ref(fit) {
      if (fit === null) return null;
      const values = packedFields.map(field => fit[field]);
      if (fit.scaleX !== undefined || fit.scaleY !== undefined) values.push(fit.scaleX ?? 1, fit.scaleY ?? 1);
      const key = values.join(',');
      if (!refs.has(key)) refs.set(key, fits.push(values)-1);
      return refs.get(key);
    }
    const rows = group.rows.map(({id,slot,before,fit,manual}) =>
      [id,slot,ref(before),ref(fit),manual ? 1 : 0]);
    group.packed = {action:group.action,fits,rows};
    return group.packed;
  }

  function unpackGroup(group) {
    if (Array.isArray(group)) return fitGroup('mirror', group, true);
    if (group?.action !== 'propagate' || !Array.isArray(group.fits) || !Array.isArray(group.rows))
      throw Error('Unknown fit history format.');
    const fits = group.fits.map(values => {
      if (!Array.isArray(values) || ![packedFields.length,sleeveFields.length].includes(values.length))
        throw Error('Invalid saved fit.');
      return Object.fromEntries(values.map((value,i) => [sleeveFields[i],value]));
    });
    const read = index => index === null ? null : Number.isInteger(index) ? fits[index] : undefined;
    const changes = group.rows.map(row => {
      if (!Array.isArray(row) || row.length !== 5 || ![0,1].includes(row[4])) throw Error('Invalid saved position.');
      const [id,slot,before,fit,manual] = row;
      return {id,slot,manual,before:read(before),fit:read(fit)};
    });
    return fitGroup('propagate', changes, true);
  }

  function commitFits(group, next, undo) {
    // Stage against a detached snapshot. One atomic storage write commits
    // the fits with their private undo history before the live maps change.
    const snapshot = exportData(), pending = [];
    const hands = new Map(snapshot.drawings.map(row => [row.id, row.gear]));
    const stamp = new Date().toISOString();
    for (const {id,slot,fit,before,manual} of group.rows) {
      const gear = hands.get(id), prior = gear[slot] || empty;
      if (undo && (manual || !sameFit(prior.fit, fit))) continue;
      const entry = {...prior, fit:undo ? before : fit, updatedAt:prior.updatedAt || stamp};
      if (marked(entry)) gear[slot] = entry;
      else delete gear[slot];
      pending.push([gearReviews.get(id),slot,gear[slot]]);
    }
    writeSnapshot(snapshot, next, true);
    for (const [entries,slot,entry] of pending) {
      if (entry) entries.set(slot,entry);
      else entries.delete(slot);
    }
    fitHistory = next;
    return pending.length;
  }

  function applyFits(action, changes) {
    const group = fitGroup(action, changes);
    if (!group.rows.length) return 0;
    return commitFits(group, [...fitHistory, group].slice(-fitHistoryLimit), false);
  }

  function mirrorUndo() {
    if (!fitHistory.length) return {count:0,skipped:0};
    const group = fitHistory.at(-1);
    const count = commitFits(group, fitHistory.slice(0,-1), true);
    return {count, skipped:group.rows.length-count};
  }

  function exportData() {
    const rows = [];
    for (const {clip, entries} of catalog.values()) {
      const {id, title, side} = clip;
      const frames = [];
      const indices = [...entries.keys()].filter(i => i !== null).sort((a,b) => a-b);
      for (const index of indices) {
        const {time, duration, title, marker, hands} = clip.frames[index];
        frames.push({
          index, number:index+1, time, duration, title, marker:marker ?? '',
          hands:hands.map(({side,pose}) => ({side,pose})),
          ...entries.get(index)
        });
      }
      // Include every animation, even if it has no decision or frame notes yet.
      rows.push({id, title, side, frameCount:clip.frames.length, ...get(id), frames});
    }
    const artwork = Array.from(drawings.values(), art => {
      const gear = {};
      for (const slot of gearReviews.get(art.id).keys()) gear[slot] = getGear(art.id, slot);
      const row = {...art, ...getDrawing(art.id), gear};
      const layers = cuffLayers.get(art.id);
      if (layers.size) row.cuffLayers = Object.fromEntries(layers);
      const pairs = cuffPairs.get(art.id);
      if (pairs.size) row.cuffPairs = Object.fromEntries(pairs);
      return row;
    });
    const snapshot = {schema, version, clips:rows, drawings:artwork,
      modelFits:Object.fromEntries(Array.from(modelFits, ([id,fit]) => [id,{...fit}]))};
    if (modelCuffLayers.size) snapshot.modelCuffLayers = Object.fromEntries(modelCuffLayers);
    if (modelCuffPairs.size) snapshot.modelCuffPairs = Object.fromEntries(modelCuffPairs);
    if (revision) snapshot.artRevision = revision.id;
    if (revision?.motion) snapshot.motionRevision = revision.motion;
    if (revision?.ink) snapshot.inkRevision = revision.ink;
    return snapshot;
  }

  function matchesFrame(entry, frame) {
    return entry.number === entry.index + 1 &&
      entry.time === frame.time && entry.duration === frame.duration &&
      entry.title === frame.title && entry.marker === (frame.marker ?? '') &&
      Array.isArray(entry.hands) && entry.hands.length === frame.hands.length &&
      frame.hands.every(({side,pose}, i) =>
        entry.hands[i]?.side === side && entry.hands[i]?.pose === pose);
  }

  // Reconstruct the exact source identity at each replaced sample. Timing,
  // markers, title prefix and hand side must still match the active timeline.
  function sourceFrame(clip, index, oldTurn, oldHold) {
    const current = clip.frames[index], number = index + 1;
    if (clip.id !== 'undertow-' + clip.side || current.hands.length !== 1 ||
        current.hands[0].side !== clip.side) return current;
    const pose = current.hands[0].pose;
    if (oldTurn && [3,4,70,71].includes(number) && pose === 'grasp_reach')
      return {...current, title:current.title.replace(/Grasp Reach$/, 'Turn Back'),
        hands:[{side:clip.side,pose:'turn_back'}]};
    if (oldHold && pose === 'turn_palm') {
      const open = number >= 10 && number <= 54;
      if (open || [55,56,65].includes(number))
        return {...current, title:current.title.replace(/Turn Palm$/, open ? 'Palm Open' : 'Palm Curl'),
          hands:[{side:clip.side,pose:open ? 'palm_open' : 'palm_curl'}]};
    }
    return current;
  }

  // Stage all annotated targets first. A pending blank or a missing target is
  // not a deletion. When two non-empty entries conflict, the import wins.
  function merge(data, importing = false) {
    if (!object(data) || data.schema !== schema || !Array.isArray(data.clips))
      throw Error('Choose a Hand Atelier animation review JSON file.');
    const allowed = history.get(data.version);
    if (data.version !== version && !allowed) throw Error('The review file is for a different animation version.');
    // A previous fit can be migrated even when the owner has not reviewed
    // the new painting. Never inherit a vote or replace a new local vote.
    const newPainting = revision?.reprojectAxes && data.artRevision !== revision.id;
    const sameFits = data.artRevision && sharedFits.includes(data.artRevision);
    const changedArt = revision && revision.id !== data.artRevision && !sameFits;
    const prior = changedArt && revision.previous && data.artRevision === revision.previous;
    const approvedTurn = changedArt && revision.approvedTurn && data.artRevision === revision.approvedTurn;
    const oldTurn = changedArt && revision.previous && (prior || !data.artRevision);
    const oldHold = revision?.approvedTurn && (approvedTurn || oldTurn);
    const needsTurnReview = changedArt && !approvedTurn;
    // Both previous Snap releases used different Strike paintings. Only the
    // first used a different registration for the finger axes and equipment.
    const oldSnap = allowed && data.version === revision.previousSnap;
    const reviewSnap = oldSnap || (allowed && data.version === revision.registeredSnap);
    const seen = new Set(), edits = [];
    function stageLayers(layers, values, pair = false) {
      if (!object(values)) throw Error('Invalid cuff layers.');
      for (const [key, value] of Object.entries(values)) {
        const [robe, cuff] = pair ? key.split('@') : [key];
        if (pair && pairKey(robe, cuff) !== key) throw Error('Invalid cuff pair.');
        readLayer(robe, value);
        if (layers) edits.push([layers, key, value]);
      }
    }
    if ('modelCuffLayers' in data) stageLayers(modelCuffLayers, data.modelCuffLayers);
    if ('modelCuffPairs' in data) stageLayers(modelCuffPairs, data.modelCuffPairs, true);
    for (const row of data.clips) {
      if (!object(row) || !Array.isArray(row.frames)) throw Error('Invalid animation review.');
      if (allowed && !allowed.ids.has(row.id))
        throw Error('Unknown animation in the previous version.');
      if (seen.has(row.id)) throw Error('Duplicate animation in review file.');
      seen.add(row.id);
      const {clip, entries} = lookup(row.id, null);
      if (row.title !== clip.title || row.side !== clip.side || row.frameCount !== clip.frames.length)
        throw Error('Animation does not match ' + clip.title + '.');
      const whole = checkReview(row);
      // The old whole-clip decision included the discarded movement. Retain its
      // text, and never replace a fresh local decision with an old one.
      const replaced = allowed?.replaced.get(clip.id);
      if (newPainting || replaced || (reviewSnap && clip.id === 'snap-' + clip.side) ||
          ((oldTurn || oldHold) && clip.id === 'undertow-' + clip.side)) {
        if (whole.note.trim()) edits.push([entries, null, {...whole,verdict:get(row.id).verdict}]);
      } else if (marked(whole)) edits.push([entries, null, whole]);
      const indices = new Set();
      for (const frame of row.frames) {
        if (!object(frame) || !Number.isInteger(frame.index)) throw Error('Invalid frame review.');
        if (indices.has(frame.index)) throw Error('Duplicate frame in ' + clip.title + '.');
        indices.add(frame.index);
        lookup(row.id, frame.index);
        const current = clip.frames[frame.index];
        const source = replaced ? replaced[frame.index] : sourceFrame(clip, frame.index, oldTurn, oldHold);
        if (!matchesFrame(frame, source))
          throw Error('Frame ' + (frame.index + 1) + ' does not match ' + clip.title + '.');
        const review = checkReview(frame);
        if (newPainting || replaced || source !== current ||
            (reviewSnap && current.hands.some(h => h.pose === 'snap_strike')) ||
            (needsTurnReview && current.hands.some(h => repainted.has(h.pose + '-' + h.side)))) {
          if (!review.note.trim()) continue;
          review.verdict = get(row.id, frame.index).verdict;
        }
        if (marked(review)) edits.push([entries, frame.index, review]);
      }
    }
    // Original v1 files only contained clips. Their absence of drawing notes
    // must not erase the ones added in this viewer.
    if ('drawings' in data) {
      if (!Array.isArray(data.drawings)) throw Error('Invalid drawing review list.');
      const seenArt = new Set();
      for (const row of data.drawings) {
        const art = object(row) && drawings.get(row.id);
        const retired = object(row) && !art && ['left','right'].includes(row.side) &&
          ((oldTurn && row.pose === 'turn_back') || (oldHold && ['palm_open','palm_curl'].includes(row.pose)) ||
           (allowed && data.version === revision.retiredSpread && row.pose === 'palm_spread' && allowed.poses.has(row.id))) &&
          row.id === row.pose + '-' + row.side;
        if (!retired && (!art || (allowed && !allowed.poses.has(row.id)) ||
            row.pose !== art.pose || row.side !== art.side))
          throw Error('Drawing does not match the pose and hand side.');
        if (seenArt.has(row.id)) throw Error('Duplicate hand drawing in review file.');
        seenArt.add(row.id);
        const notesOnly = (needsTurnReview && repainted.has(row.id)) || (oldSnap && row.pose === 'snap_strike');
        const registered = !retired && !notesOnly &&
          (!changedArt || approvedTurn || prior || (!data.artRevision && !changedSinceBase.has(row.id)));
        if ('cuffLayers' in row) stageLayers(registered && cuffLayers.get(row.id), row.cuffLayers);
        if ('cuffPairs' in row) stageLayers(registered && cuffPairs.get(row.id), row.cuffPairs, true);
        let axes = readAxes(row.id, 'axes' in row ? row.axes : noAxes, registered);
        if (registered && newPainting)
          axes = readAxes(row.id, revision.reprojectAxes(row.id, axes));
        const review = checkReview(row, axes);
        // Keep the older local snapshot intact. A traced finger only
        // controls equipment on artwork with the same registration.
        if (!registered) review.axes = {...noAxes};
        if (newPainting || notesOnly || (reviewSnap && row.pose === 'snap_strike')) review.verdict = 'pending';
        // A fit belongs to an item, not to the underlying painting. A slot can
        // be reviewed even if the drawing itself is still pending.
        if ('gear' in row) {
          if (!object(row.gear)) throw Error('Invalid gear review list.');
          for (const [slot, record] of Object.entries(row.gear)) {
            if (!slots.has(slot) || !object(record)) throw Error('Invalid gear review.');
            const fit = readFit('fit' in record ? record.fit : null, slot);
            const item = checkReview(record, undefined, fit);
            if (retired) continue;
            if (!registered) item.fit = null;
            if (newPainting || notesOnly) item.verdict = 'pending';
            if (!marked(item)) continue;
            const entries = gearSlots(row.id, slot);
            const merged = getGear(row.id,slot);
            if (item.verdict !== 'pending') merged.verdict = item.verdict;
            if (item.note.trim()) merged.note = item.note;
            if (item.fit) merged.fit = item.fit;
            if (marked(merged)) {
              merged.updatedAt = item.updatedAt;
              edits.push([entries, slot, merged]);
            }
          }
        }
        if (retired || !marked(review)) continue;
        // Files written before axes and partial tracings can fill in missing
        // information without erasing any other finger or the local review.
        const merged = getDrawing(row.id);
        if (review.verdict !== 'pending') merged.verdict = review.verdict;
        if (review.note.trim()) merged.note = review.note;
        for (const finger of fingers)
          if (review.axes[finger] !== null) merged.axes[finger] = review.axes[finger];
        merged.updatedAt = review.updatedAt;
        edits.push([drawingReviews, row.id, merged]);
      }
    }
    if ('modelFits' in data) {
      if (!object(data.modelFits)) throw Error('Invalid gear model fits.');
      for (const [id, value] of Object.entries(data.modelFits)) {
        checkModel(id);
        const fit = readFit(value, id);
        if (fit) edits.push([modelFits, id, fit]);
      }
    }
    // Imported geometry supersedes the undo stack. If a transaction would
    // lose that history, first make sure the replacement is safely stored.
    const reset = importing && fitHistory.length;
    const rollback = reset && edits.map(([entries,index]) => [entries,index,entries.get(index)]);
    for (const [entries, index, value] of edits) entries.set(index, value);
    if (reset) {
      try {
        writeSnapshot(exportData(), [], true);
        fitHistory = [];
      } catch (error) {
        for (const [entries,index,value] of rollback) {
          if (value === undefined) entries.delete(index);
          else entries.set(index,value);
        }
        throw error;
      }
    } else if (importing) persist();
  }

  function writeSnapshot(snapshot, groups, strict = false) {
    // Keep the original key and public schema. No undo data is returned by
    // exportData or loaded from the owner's imported JSON.
    if (groups.length) snapshot._mirrorUndo = groups.map(packGroup);
    const text = JSON.stringify(snapshot);
    if (strict) {
      if (!stored || !storage) throw Error('Local review is not saved. Export a backup before editing fits.');
      let current;
      try { current = storage.getItem(key); }
      catch { throw Error('Cannot check the saved review. Allow local storage and retry.'); }
      if (current !== savedText) throw Error('Review changed in another tab. Reload before continuing.');
    }
    try { storage.setItem(key, text); }
    catch { throw Error('Could not save the review and fit history. Check available browser storage.'); }
    savedText = text;
    stored = true;
  }

  function persist() {
    try {
      writeSnapshot(exportData(), fitHistory);
    } catch {
      stored = false;
    }
  }

  try {
    // Even reading the localStorage property can throw on file URLs.
    if (storage === undefined) storage = globalThis.localStorage;
    // Load exactly one snapshot. Falling back must never restore a cleared
    // annotation over the most recent review or write to an older key.
    stored = true;
    for (const candidate of candidates) {
      const raw = storage.getItem(candidate.key);
      if (raw === null) continue;
      const snapshot = JSON.parse(raw);
      if (snapshot?.version !== candidate.source) throw Error('Mismatched review storage version.');
      merge(snapshot);
      if (candidate.key === key) savedText = raw;
      if (candidate.source === version) {
        // A damaged or obsolete private stack must never hide valid work.
        if ((snapshot.artRevision === revision?.id || snapshot.artRevision === revision?.previousPaint) && Array.isArray(snapshot._mirrorUndo)) {
          try {
            fitHistory = snapshot._mirrorUndo.slice(-fitHistoryLimit)
              .map(unpackGroup).filter(group => group.rows.length);
          } catch { fitHistory = []; }
        }
      }
      if (candidate.source !== version) persist();
      break;
    }
  } catch {
    stored = false;
  }

  return {
    get, set, getDrawing, setDrawing, getGear, setGear, getModelFit, setModelFit,
    getCuffLayer, setCuffLayer, getCuffPair, setCuffPair, exportData,
    applyMirror(changes) { return applyFits('mirror', changes); },
    applyPropagation(changes) { return applyFits('propagate', changes); },
    lastFitAction() { return fitHistory.at(-1)?.action ?? null; },
    mirrorUndo, mirrorDepth() { return fitHistory.length; },
    importData(data) { merge(data, true); },
    saved() { return stored; }
  };
}
