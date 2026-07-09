const https = require('https');
const fs = require('fs');
const path = require('path');

const PORT = 5151;
const HOST = 'siakad.local.org';
const PUBLIC_DIR = path.join(__dirname, 'build', 'web');

const options = {
  key: fs.readFileSync(path.join(__dirname, 'certs', 'siakad.local.org-key.pem')),
  cert: fs.readFileSync(path.join(__dirname, 'certs', 'siakad.local.org.pem')),
};

const server = https.createServer(options, (req, res) => {
  // Extract path and decode URL-encoded characters
  const reqPath = decodeURIComponent(req.url.split('?')[0]);
  let filePath = path.join(PUBLIC_DIR, reqPath);
  
  // If the path points to a directory, check for index.html
  if (fs.existsSync(filePath) && fs.statSync(filePath).isDirectory()) {
    filePath = path.join(filePath, 'index.html');
  }

  // SPA fallback: If file doesn't exist, serve the root index.html
  if (!fs.existsSync(filePath)) {
    filePath = path.join(PUBLIC_DIR, 'index.html');
  }

  const ext = path.extname(filePath).toLowerCase();
  const mimeTypes = {
    '.html': 'text/html',
    '.js': 'text/javascript',
    '.css': 'text/css',
    '.json': 'application/json',
    '.png': 'image/png',
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.gif': 'image/gif',
    '.svg': 'image/svg+xml',
    '.ico': 'image/x-icon',
    '.wasm': 'application/wasm',
    '.ttf': 'font/ttf',
    '.otf': 'font/otf',
    '.woff': 'font/woff',
    '.woff2': 'font/woff2'
  };

  const contentType = mimeTypes[ext] || 'application/octet-stream';

  fs.readFile(filePath, (error, content) => {
    if (error) {
      res.writeHead(500, { 'Content-Type': 'text/plain' });
      res.end('500 Internal Server Error: ' + error.code);
    } else {
      res.writeHead(200, { 
        'Content-Type': contentType,
        'Cache-Control': 'no-cache, no-store, must-revalidate',
        'Pragma': 'no-cache',
        'Expires': '0'
      });
      res.end(content, 'utf-8');
    }
  });
});

server.listen(PORT, HOST, () => {
  console.log(`\x1b[32m✔ Local TLS/HTTPS Server running at:\x1b[0m`);
  console.log(`\x1b[36m👉 https://${HOST}:${PORT}/\x1b[0m`);
  console.log(`\x1b[90mPress Ctrl+C to stop the server\x1b[0m`);
});

// Graceful shutdown on Ctrl+C (SIGINT) or SIGTERM
const shutdown = () => {
  console.log('\n\x1b[33mStopping local HTTPS server...\x1b[0m');
  process.exit(0);
};

process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);

// Windows specific Ctrl+C handling via readline
if (process.platform === 'win32') {
  const readline = require('readline');
  const rl = readline.createInterface({
    input: process.stdin,
    output: process.stdout
  });

  rl.on('SIGINT', () => {
    process.emit('SIGINT');
  });
}
