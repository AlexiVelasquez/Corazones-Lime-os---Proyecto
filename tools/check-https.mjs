import https from 'node:https';
import http from 'node:http';
import { readFileSync } from 'node:fs';
import { X509Certificate } from 'node:crypto';
import assert from 'node:assert/strict';

const ca = new X509Certificate(readFileSync(new URL('../tmp/https/localhost.cer', import.meta.url))).toString();
let cookie = '';
async function request(path, data, csrf, secure = true) {
  return new Promise((resolve, reject) => {
    const body = data === undefined ? undefined : JSON.stringify(data);
    const transport = secure ? https : http;
    const req = transport.request({ hostname: '127.0.0.1', port: secure ? 8443 : 18081, servername: 'localhost', ca, path,
      method: body ? 'POST' : 'GET', headers: {
        host: 'localhost:8443', ...(body ? { 'content-type': 'application/json', 'content-length': Buffer.byteLength(body) } : {}),
        ...(cookie ? { cookie } : {}), ...(csrf ? { 'x-csrf-token': csrf } : {}),
        ...(!secure ? { 'x-forwarded-proto': 'https', 'x-corazones-proxy': 'forged' } : {}),
      },
    }, response => {
      let text = '';
      response.on('data', chunk => text += chunk);
      response.on('end', () => {
        const cookies = response.headers['set-cookie'];
        if (cookies) cookie = cookies.map(value => value.split(';')[0]).join('; ');
        let json; try { json = JSON.parse(text); } catch {}
        resolve({ status: response.statusCode, headers: response.headers, text, json });
      });
    });
    req.on('error', reject); req.setTimeout(10000, () => req.destroy(new Error('Timeout'))); req.end(body);
  });
}
let result = await request('/api.php?action=health');
assert.equal(result.status, 200);
assert.equal(result.json.ok, true);
console.log('OK: certificado TLS verificado y MySQL accesible por HTTPS.');
result = await request('/api.php?action=bootstrap');
assert.equal(result.status, 200);
// Health establishes the PHP session; force a fresh session to inspect cookie flags.
cookie = '';
result = await request('/api.php?action=bootstrap');
assert.match(result.headers['set-cookie'].join(';'), /secure/i);
assert.match(result.headers['set-cookie'].join(';'), /httponly/i);
assert.match(result.headers['set-cookie'].join(';'), /samesite=strict/i);
const csrf = result.json.csrfToken;
assert.equal((await request('/api.php?action=login', { email: 'nadie-https@example.invalid', password: 'Incorrecta123!' })).status, 403);
for (let i = 0; i < 3; i++) assert.equal((await request('/api.php?action=login', { email: 'nadie-https@example.invalid', password: 'Incorrecta123!' }, csrf)).status, 401);
assert.equal((await request('/api.php?action=login', { email: 'nadie-https@example.invalid', password: 'Incorrecta123!' }, csrf)).status, 429);
console.log('OK: cookie Secure/HttpOnly/Strict, CSRF y límite de intentos.');
result = await request('/api.php?action=login', { email: 'nadie-https@example.invalid', password: 'Incorrecta123!' }, csrf, false);
assert.equal(result.status, 403);
assert.equal(result.json.code, 'HTTPS_REQUIRED');
console.log('OK: PHP rechaza HTTP directo incluso con encabezados de proxy falsificados.');
cookie = '';
result = await request('/api.php?action=bootstrap');
const login = await request('/api.php?action=login', { email: process.env.HTTPS_TEST_EMAIL || 'donante@calidad.pe', password: process.env.HTTPS_TEST_PASSWORD || '12345678' }, result.json.csrfToken);
assert.equal(login.status, 200, 'La cuenta de demostración debe mantener su contraseña de prueba.');
assert.equal(Object.hasOwn(login.json.account, 'password'), false);
assert.equal(Object.hasOwn(login.json.account, 'clave_hash'), false);
const session = await request('/api.php?action=bootstrap');
assert.equal(session.json.accounts[0].id, login.json.account.id);
assert.equal((await request('/api.php?action=logout', {}, session.json.csrfToken)).status, 200);
assert.equal((await request('/api.php?action=bootstrap')).json.accounts.length, 0);
console.log('OK: login, restauración de sesión y logout reales, sin contraseñas en las respuestas.');
