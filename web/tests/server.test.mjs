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

test('Refract proxy enforces allowlist, forwards bearer token or injects server-side REFRACT_API_KEY without leaking it', async () => {
  const seen = [];
  const mockRefract = http.createServer((req, res) => {
    let raw = '';
    req.on('data', (c) => (raw += c));
    req.on('end', () => {
      seen.push({
        method: req.method,
        url: req.url,
        auth: req.headers['authorization'],
        body: raw ? JSON.parse(raw) : null,
      });
      if (req.method === 'GET' && req.url === '/v1/me') {
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ id: 'mem-1', username: 'dukko', display_name: 'Duccio', credential: { scopes: ['profile:read', 'ratings:write'] } }));
        return;
      }
      if (req.method === 'GET' && req.url === '/v1/changes/head') {
        if (req.headers['if-none-match'] === 'W/"cursor-1"') {
          res.writeHead(304, { ETag: 'W/"cursor-1"' });
          res.end();
          return;
        }
        res.writeHead(200, { 'Content-Type': 'application/json', ETag: 'W/"cursor-2"' });
        res.end(JSON.stringify({ cursor: 'cursor-2' }));
        return;
      }
      if (req.method === 'GET' && req.url.startsWith('/v1/games/library')) {
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ data: [], next_cursor: null, has_more: false }));
        return;
      }
      if (req.method === 'DELETE' && req.url === '/v1/ratings/games/gam-1') {
        res.writeHead(204);
        res.end();
        return;
      }
      if (req.method === 'PUT' && req.url === '/v1/ratings/movies/mov-1') {
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ value: JSON.parse(raw).value }));
        return;
      }
      res.writeHead(404, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ title: 'Not found', status: 404 }));
    });
  });

  const refractBaseUrl = await listen(mockRefract);
  const proxy = createServer({
    refractBaseUrl,
    refractApiKey: 'rfk_super_secret_test',
    version: '1.0.0',
  });
  const proxyUrl = await listen(proxy);

  try {
    const configText = await (await fetch(`${proxyUrl}/api/config`)).text();
    assert.equal(configText.includes('rfk_super_secret_test'), false, 'secret Refract key must never leak in /api/config');
    const config = JSON.parse(configText);
    assert.equal(config.serverHasRefractKey, true);

    const blocked = await fetch(`${proxyUrl}/api/refract/lists`);
    assert.equal(blocked.status, 403);

    const meRes = await fetch(`${proxyUrl}/api/refract/me`);
    assert.equal(meRes.status, 200);
    const me = await meRes.json();
    assert.equal(me.username, 'dukko');
    assert.equal(seen[0].auth, 'Bearer rfk_super_secret_test');

    const putRes = await fetch(`${proxyUrl}/api/refract/ratings/movies/mov-1`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'application/json',
        Authorization: 'Bearer rfk_client_token',
      },
      body: JSON.stringify({ value: 8 }),
    });
    assert.equal(putRes.status, 200);
    assert.equal(seen[1].url, '/v1/ratings/movies/mov-1');
    assert.equal(seen[1].auth, 'Bearer rfk_client_token');
    assert.deepEqual(seen[1].body, { value: 8 });

    const delRes = await fetch(`${proxyUrl}/api/refract/ratings/games/gam-1`, {
      method: 'DELETE',
    });
    assert.equal(delRes.status, 204);
    assert.equal(seen[2].url, '/v1/ratings/games/gam-1');
    assert.equal(seen[2].auth, 'Bearer rfk_super_secret_test');

    const gamesRes = await fetch(`${proxyUrl}/api/refract/games/library?limit=200&cursor=page2`);
    assert.equal(gamesRes.status, 200);
    assert.equal(seen[3].url, '/v1/games/library?limit=200&cursor=page2');
    assert.equal(seen[3].auth, 'Bearer rfk_super_secret_test');

    const head200 = await fetch(`${proxyUrl}/api/refract/changes/head`);
    assert.equal(head200.status, 200);
    assert.equal(head200.headers.get('etag'), 'W/"cursor-2"');

    const head304 = await fetch(`${proxyUrl}/api/refract/changes/head`, {
      headers: { 'If-None-Match': 'W/"cursor-1"' },
    });
    assert.equal(head304.status, 304);
    assert.equal(head304.headers.get('etag'), 'W/"cursor-1"');
  } finally {
    await close(proxy);
    await close(mockRefract);
  }
});

test('game artwork endpoint queries Steam search, prefers vertical box art, and caches results', async () => {
  let searchCalls = 0;
  let headCalls = 0;
  const mockSteam = http.createServer((req, res) => {
    if (req.url.startsWith('/api/storesearch/')) {
      searchCalls += 1;
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(
        JSON.stringify({
          total: 1,
          items: [{ id: 1145360, name: 'Hades', tiny_image: 'https://cdn.example/tiny.jpg' }],
        })
      );
      return;
    }
    if (req.method === 'HEAD' && req.url === '/store_item_assets/steam/apps/1145360/library_600x900.jpg') {
      headCalls += 1;
      res.writeHead(200, { 'Content-Type': 'image/jpeg' });
      res.end();
      return;
    }
    res.writeHead(404);
    res.end();
  });

  const steamBaseUrl = await listen(mockSteam);
  const proxy = createServer({
    steamSearchBaseUrl: steamBaseUrl,
    steamCdnBaseUrl: steamBaseUrl,
    version: '1.0.0',
  });
  const proxyUrl = await listen(proxy);

  try {
    const first = await (await fetch(`${proxyUrl}/api/artwork/game?title=Hades`)).json();
    assert.equal(first.url, `${steamBaseUrl}/store_item_assets/steam/apps/1145360/library_600x900.jpg`);
    assert.equal(searchCalls, 1);
    assert.equal(headCalls, 1);

    const second = await (await fetch(`${proxyUrl}/api/artwork/game?title=hades!`)).json();
    assert.equal(second.url, first.url);
    assert.equal(searchCalls, 1, 'second lookup should be served from memory cache');

    const [c1, c2] = await Promise.all([
      fetch(`${proxyUrl}/api/artwork/game?title=Hades%20Two`).then((r) => r.json()),
      fetch(`${proxyUrl}/api/artwork/game?title=hades%20two`).then((r) => r.json()),
    ]);
    assert.equal(c1.url, c2.url);
    assert.equal(searchCalls, 2, 'concurrent lookups for the same title should share one Steam request');
  } finally {
    await close(proxy);
    await close(mockSteam);
  }
});
