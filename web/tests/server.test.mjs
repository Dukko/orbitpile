import test from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import { createServer } from '../server.mjs';

function listen(server) {
  return new Promise((resolve) => {
    server.listen(0, '127.0.0.1', () => {
      const addr = server.address();
      resolve(`http://127.0.0.1:${addr.port}`);
    });
  });
}

function close(server) {
  return new Promise((resolve) => server.close(() => resolve()));
}

test('proxy enforces allowlist, forwards API key, and injects server-side BOOKORBIT_API_KEY without leaking it', async () => {
  const seen = [];
  const mockBookOrbit = http.createServer((req, res) => {
    let raw = '';
    req.on('data', (c) => (raw += c));
    req.on('end', () => {
      seen.push({
        method: req.method,
        url: req.url,
        apiKey: req.headers['x-api-key'],
        body: raw ? JSON.parse(raw) : null,
      });
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(
        JSON.stringify({
          rating: 4,
          ratingExact: null,
          bookRatingChanged: true,
          cawpile: { variant: 'fiction', scores: { c: 8, a: 8, w: 8, p: 8, i: 8, l: 8, e: 8 }, score: 8.0 },
        })
      );
    });
  });

  const bookorbitUrl = await listen(mockBookOrbit);
  const proxy = createServer({
    bookorbitUrl,
    bookorbitApiKey: 'super-secret-key',
    allowCustomServer: false,
    version: '1.0.0',
  });
  const proxyUrl = await listen(proxy);

  try {
    const health = await (await fetch(`${proxyUrl}/api/health`)).json();
    assert.deepEqual(health, { ok: true, version: '1.0.0' });

    const configText = await (await fetch(`${proxyUrl}/api/config`)).text();
    assert.equal(configText.includes('super-secret-key'), false, 'secret API key must never leak in /api/config');
    const config = JSON.parse(configText);
    assert.equal(config.defaultServerUrl, bookorbitUrl);
    assert.equal(config.allowCustomServer, false);
    assert.equal(config.serverHasApiKey, true);

    const blocked = await fetch(`${proxyUrl}/api/bookorbit/users/delete-all`, { method: 'DELETE' });
    assert.equal(blocked.status, 403);

    const lockedTarget = await fetch(`${proxyUrl}/api/bookorbit/app-info`, {
      headers: { 'X-BookOrbit-URL': 'https://evil.example.com' },
    });
    assert.equal(lockedTarget.status, 403);

    const putRes = await fetch(`${proxyUrl}/api/bookorbit/reading-history/42/cawpile`, {
      method: 'PUT',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ variant: 'fiction', scores: { c: 8, a: 8, w: 8, p: 8, i: 8, l: 8, e: 8 } }),
    });
    assert.equal(putRes.status, 200);
    assert.equal(seen.length, 1);
    assert.equal(seen[0].url, '/api/v1/reading-history/42/cawpile');
    assert.equal(seen[0].apiKey, 'super-secret-key');
    assert.equal(seen[0].body.variant, 'fiction');
  } finally {
    await close(proxy);
    await close(mockBookOrbit);
  }
});
