import https from 'node:https';
import http from 'node:http';
import { spawn } from 'node:child_process';
import { randomBytes } from 'node:crypto';
import { readFile, stat, realpath } from 'node:fs/promises';
import { dirname, resolve, sep, extname } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const staticRoot = await realpath(resolve(root, 'portable/app'));
const port = Number(process.env.HTTPS_PORT || 8443);
const phpPort = Number(process.env.PHP_INTERNAL_PORT || 18081);
const token = randomBytes(32).toString('hex');
const phpPath = process.env.PHP_EXECUTABLE;
if (!phpPath) throw new Error('Falta PHP_EXECUTABLE. Ejecuta INICIAR_HTTPS.bat.');
const pfx = await readFile(resolve(root, 'tmp/https/localhost.pfx'));
const passphrase = process.env.CORAZONES_TLS_PASSWORD;
delete process.env.CORAZONES_TLS_PASSWORD;
const phpArgs = [...(process.env.PHP_INI ? ['-c', process.env.PHP_INI] : []), '-S', `127.0.0.1:${phpPort}`, '-t', resolve(root, 'backend')];
const php = spawn(phpPath, phpArgs, {
  cwd: root, windowsHide: true, stdio: ['ignore', 'ignore', 'pipe'],
  env: { ...process.env, CORAZONES_PROXY_TOKEN: token },
});
php.stderr.on('data', chunk => process.stderr.write(chunk));
php.on('error', error => { console.error('No se pudo iniciar PHP:', error.message); process.exit(1); });
let stopping = false;
php.on('exit', () => { if (!stopping) { console.error('PHP se detuvo.'); process.exit(1); } });
const headers = {
  'Content-Security-Policy': "default-src 'self'; base-uri 'self'; object-src 'none'; frame-ancestors 'none'; frame-src https://www.google.com https://maps.google.com; img-src 'self' data:; font-src 'self' data:; style-src 'self' 'unsafe-inline'; script-src 'self'; connect-src 'self'",
  'X-Content-Type-Options': 'nosniff', 'X-Frame-Options': 'DENY',
  'Referrer-Policy': 'no-referrer', 'Cache-Control': 'no-store',
  'Permissions-Policy': 'camera=(), microphone=(), geolocation=()',
};
const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8', '.json': 'application/json', '.svg': 'image/svg+xml', '.png': 'image/png', '.jpg': 'image/jpeg', '.webp': 'image/webp', '.ico': 'image/x-icon', '.woff2': 'font/woff2' };
function allowedHost(value, expectedPort) {
  return [`localhost:${expectedPort}`, `127.0.0.1:${expectedPort}`, `[::1]:${expectedPort}`].includes(value);
}
const server = https.createServer({ pfx, passphrase, minVersion: 'TLSv1.2' }, async (req, res) => {
  for (const [key, value] of Object.entries(headers)) res.setHeader(key, value);
  if (!allowedHost(req.headers.host, port)) { res.writeHead(400).end('Host no permitido'); return; }
  const url = new URL(req.url, `https://localhost:${port}`);
  if (url.pathname === '/api.php') {
    let body;
    try {
      const chunks = [];
      let bytes = 0;
      for await (const chunk of req) {
        bytes += chunk.length;
        if (bytes > 1048576) { res.writeHead(413).end(); return; }
        chunks.push(chunk);
      }
      body = Buffer.concat(chunks);
    } catch { res.writeHead(400).end(); return; }
    // Rebuild proxy headers: never trust forwarded headers supplied by clients.
    const forwarded = { host: req.headers.host, 'x-corazones-proxy': token, 'x-forwarded-proto': 'https', 'content-length': body.length };
    for (const name of ['content-type', 'cookie', 'origin', 'x-csrf-token']) {
      if (req.headers[name]) forwarded[name] = req.headers[name];
    }
    const upstream = http.request({ hostname: '127.0.0.1', port: phpPort, path: url.pathname + url.search, method: req.method, headers: forwarded }, response => {
      res.writeHead(response.statusCode, { ...response.headers, ...headers, 'Content-Security-Policy': "default-src 'none'; frame-ancestors 'none'" });
      response.pipe(res);
    });
    upstream.setTimeout(15000, () => upstream.destroy(new Error('API timeout')));
    upstream.on('error', () => { if (!res.headersSent) res.writeHead(502, { 'Content-Type': 'application/json' }); res.end('{"error":"No se pudo conectar con la API."}'); });
    req.on('aborted', () => upstream.destroy());
    upstream.end(body);
    return;
  }
  if (!['GET', 'HEAD'].includes(req.method)) { res.writeHead(405).end(); return; }
  try {
    const pathname = decodeURIComponent(url.pathname);
    let path = resolve(staticRoot, '.' + pathname);
    if (!path.startsWith(staticRoot + sep) && path !== staticRoot) { res.writeHead(403).end(); return; }
    if (path === staticRoot || !extname(path)) path = resolve(staticRoot, 'index.html');
    path = await realpath(path);
    if (!path.startsWith(staticRoot + sep) || !(await stat(path)).isFile()) { res.writeHead(404).end(); return; }
    res.setHeader('Content-Type', types[extname(path)] || 'application/octet-stream');
    res.end(req.method === 'HEAD' ? undefined : await readFile(path));
  } catch { res.writeHead(404).end('No encontrado'); }
});

// Remove the old HTTP origin's authentication cache before moving to HTTPS.
const migrationScript = `try{localStorage.removeItem('calidad.v1.accounts');localStorage.removeItem('calidad.v1.session')}catch{}location.replace('https://'+location.hostname+':${port}/ingresar');`;
const redirect = http.createServer((req, res) => {
  if (!allowedHost(req.headers.host, 8080)) { res.writeHead(400).end(); return; }
  if (req.method !== 'GET') { res.writeHead(403).end('Usa HTTPS'); return; }
  res.setHeader('Cache-Control', 'no-store');
  res.setHeader('Content-Security-Policy', "default-src 'none'; script-src 'self'; base-uri 'none'; frame-ancestors 'none'");
  res.setHeader('X-Content-Type-Options', 'nosniff');
  if (req.url === '/limpiar-acceso.js') { res.setHeader('Content-Type', 'text/javascript'); res.end(migrationScript); return; }
  res.setHeader('Content-Type', 'text/html; charset=utf-8');
  res.end('<!doctype html><html lang="es"><title>Acceso seguro</title><p>Abriendo la conexión segura…</p><script src="/limpiar-acceso.js"></script></html>');
});
redirect.on('error', () => console.warn('El puerto 8080 está ocupado. Cierra el servidor HTTP anterior y reinicia para limpiar su almacenamiento y redirigir a HTTPS.'));
function stop() { if (stopping) return; stopping = true; server.close(); redirect.close(); php.kill(); }
process.on('exit', stop);
process.on('SIGINT', () => { stop(); process.exit(0); });
process.on('SIGTERM', () => { stop(); process.exit(0); });
server.on('error', error => { console.error(error.message); stop(); process.exit(1); });

// Verify that the PHP process on this port accepts this instance's secret.
let ready = false;
for (let attempt = 0; attempt < 30; attempt++) {
  await new Promise(resolve => setTimeout(resolve, 200));
  ready = await new Promise(resolve => {
    const check = http.get({ hostname: '127.0.0.1', port: phpPort, path: '/api.php?action=health', headers: { host: `localhost:${port}`, 'x-corazones-proxy': token, 'x-forwarded-proto': 'https' } }, response => {
      response.resume(); resolve(response.statusCode === 200);
    });
    check.setTimeout(1000, () => check.destroy());
    check.on('error', () => resolve(false));
  });
  if (ready) break;
}
if (!ready) { stop(); throw new Error('PHP/MySQL no respondió. Revisa la configuración de la base de datos.'); }
server.listen(port, '127.0.0.1', () => {
  console.log(`Corazones Limeños: https://localhost:${port}/ingresar`);
  console.log('API: mismo origen HTTPS. PHP interno: solo loopback. Ctrl+C para detener.');
  redirect.listen(8080, '127.0.0.1');
  if (process.env.CORAZONES_OPEN_BROWSER === '1') {
    spawn('powershell.exe', ['-NoProfile', '-Command', `Start-Process 'https://localhost:${port}/ingresar'`], { windowsHide: true, stdio: 'ignore' });
  }
});
