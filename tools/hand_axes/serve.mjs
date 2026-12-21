// Local review only. Never serve the checkout or the archived studies.
import { gameVideo, gameProfile } from './game-video.mjs';
import http from 'node:http';
import fs from 'node:fs';
import { fileURLToPath } from 'node:url';

const file = process.argv[2] || fileURLToPath(new URL('../../proof/hand_axes/Atelier.html',import.meta.url));
fs.accessSync(file,fs.constants.R_OK);
http.createServer((request,response)=>{
  const path = request.url.split('?')[0];
  if (['/retro.json','/preview.json'].includes(path) && request.method==='GET' &&
      ['127.0.0.1:8731','localhost:8731'].includes(request.headers.host)) {
    // Local file tabs have an opaque origin. Share only the filtered preview
    // fields via credential-free GET, never the HTML or a project file.
    if(path==='/preview.json'&&request.headers.origin==='null'){
      response.setHeader('Access-Control-Allow-Origin','null');
      response.setHeader('Vary','Origin');
    }
    response.writeHead(200,{'Content-Type':'application/json','Cache-Control':'no-store',
      'Cross-Origin-Resource-Policy':'same-origin','X-Content-Type-Options':'nosniff'});
    response.end(JSON.stringify(path==='/retro.json'?gameVideo():gameProfile()));
    return;
  }
  if (!['/','/HandAxes.html','/Atelier.html'].includes(path) ||
      !['GET','HEAD'].includes(request.method)) {
    response.writeHead(404).end();
    return;
  }
  response.setHeader('X-Atelier-Retro','1');
  fs.readFile(file,(error,html)=>{
    if (error) return response.writeHead(503).end('Atelier is being updated.');
    response.writeHead(200,{'Content-Type':'text/html; charset=utf-8','Content-Length':html.length,
      'Cache-Control':'no-store','X-Content-Type-Options':'nosniff'});
    response.end(request.method==='HEAD'?undefined:html);
  });
}).listen(8731,'127.0.0.1',()=>console.log('http://127.0.0.1:8731/'));
