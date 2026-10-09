const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');

const root = path.resolve(__dirname, '../.preview/source/build/web');
const port = 8766;
const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.json': 'application/json', '.css': 'text/css', '.svg': 'image/svg+xml', '.png': 'image/png', '.wasm': 'application/wasm', '.otf': 'font/otf', '.ttf': 'font/ttf' };

if (!fs.existsSync(path.join(root, 'index.html'))) {
  console.error('The app has not been built. Open start-preview.cmd first.');
  process.exitCode = 1;
} else {
  http.createServer((req, res) => {
    let file;
    try {
      const url = new URL(req.url, 'http://127.0.0.1');
      file = path.resolve(root, '.' + decodeURIComponent(url.pathname));
    } catch {
      res.writeHead(400); return res.end('Invalid address');
    }
    if (file !== root && !file.startsWith(root + path.sep)) {
      res.writeHead(403); return res.end('Forbidden');
    }
    if (file === root) file = path.join(root, 'index.html');
    fs.readFile(file, (error, data) => {
      if (error) { res.writeHead(404); return res.end('Not found'); }
      res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
      res.end(data);
    });
  }).listen(port, '0.0.0.0', () => {
    console.log('\nUB Transit is ready. Connect your iPhone to the same Wi-Fi.');
    console.log(`Computer preview: http://127.0.0.1:${port}/`);
    for (const addresses of Object.values(os.networkInterfaces())) {
      for (const address of addresses || []) {
        if (address.family === 'IPv4' && !address.internal && /^(192\.168\.|10\.|172\.(1[6-9]|2\d|3[01])\.)/.test(address.address)) {
          console.log(`Open in iPhone Safari: http://${address.address}:${port}/`);
        }
      }
    }
    console.log('Keep this window and computer on while using the app.');
    console.log('Press Ctrl+C to stop.');
  }).on('error', error => {
    if (error.code === 'EADDRINUSE') console.error('Port 8766 is busy. Close your previous UB Transit preview window, then run start-preview.cmd again.');
    else console.error('Could not start the preview: ' + error.message);
    process.exitCode = 1;
  });
}
