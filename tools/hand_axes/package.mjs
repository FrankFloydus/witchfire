// Build the offline study. Artwork and annotations stay local to the owner.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const out = path.resolve(here, '../../proof/hand_axes');
const read = name => fs.readFileSync(path.join(here, name), 'utf8');
const poses = JSON.parse(fs.readFileSync(path.join(out, 'poses.json'), 'utf8'));
const template = read('viewer.html');
if (poses.length !== 19 || template.split('<!--PAYLOAD-->').length !== 2)
  throw new Error('Review the exported pose list and viewer template.');
const images = poses.map(p => {
  const file = path.join(out, 'web', path.basename(p.file));
  return 'data:image/png;base64,' + fs.readFileSync(file).toString('base64');
});
const js = "'use strict';\nconst poses = " + JSON.stringify(poses) +
  ";\nconst images = " + JSON.stringify(images) + ";\n" + read('viewer.js');
const html = template.replace('<!--PAYLOAD-->', () => '<script>\n' + js + '\n</script>');
fs.writeFileSync(path.join(out, 'HandAxes.html'), html);
console.log('Built a standalone viewer for', images.length, 'poses.');
