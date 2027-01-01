import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const MIME_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.webmanifest': 'application/manifest+json; charset=utf-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.webp': 'image/webp',
  '.ico': 'image/x-icon',
  '.woff2': 'font/woff2',
};

const ALLOWED_ROUTES = [
  { methods: ['GET'], pattern: /^app-info$/ },
  { methods: ['POST'], pattern: /^auth\/login$/ },
  { methods: ['GET'], pattern: /^reading-history$/ },
  { methods: ['PUT', 'DELETE'], pattern: /^reading-history\/\d+\/cawpile$/ },
  { methods: ['PUT', 'DELETE'], pattern: /^books\/\d+\/cawpile$/ },
  { methods: ['GET'], pattern: /^books\/\d+\/thumbnail$/ },
  { methods: ['GET'], pattern: /^books\/\d+\/cover$/ },
];

const REFRACT_ALLOWED_ROUTES = [
  { methods: ['GET'], pattern: /^me$/ },
  { methods: ['GET'], pattern: /^changes\/head$/ },
  { methods: ['GET'], pattern: /^library$/ },
  { methods: ['GET'], pattern: /^history\/movies$/ },
  { methods: ['GET'], pattern: /^ratings$/ },
  { methods: ['GET'], pattern: /^games\/library$/ },
  { methods: ['GET'], pattern: /^ratings\/games$/ },
  { methods: ['PUT', 'DELETE'], pattern: /^ratings\/movies\/[A-Za-z0-9_-]+$/ },
  { methods: ['PUT', 'DELETE'], pattern: /^ratings\/games\/[A-Za-z0-9_-]+$/ },
];

export function normalizeBaseUrl(raw) {
  if (!raw || typeof raw !== 'string') return null;
  let trimmed = raw.trim();
  if (!trimmed) return null;
  if (!trimmed.includes('://')) {
    trimmed = `https://${trimmed}`;
  }
  while (trimmed.endsWith('/')) {
    trimmed = trimmed.slice(0, -1);
  }
  if (trimmed.toLowerCase().endsWith('/api/v1')) {
    trimmed = trimmed.slice(0, -'/api/v1'.length);
  }
  while (trimmed.endsWith('/')) {
    trimmed = trimmed.slice(0, -1);
  }
  try {
    const parsed = new URL(trimmed);
    if (parsed.protocol !== 'http:' && parsed.protocol !== 'https:') return null;
    if (!parsed.host) return null;
    return parsed.origin + parsed.pathname.replace(/\/+$/, '');
  } catch {
    return null;
  }
}

function readAppVersion() {
  const candidates = [
    path.join(__dirname, '..', 'VERSION'),
    path.join(__dirname, 'VERSION'),
  ];
  for (const file of candidates) {
    try {
      const text = fs.readFileSync(file, 'utf8').trim();
      if (text) return text.split('+')[0];
    } catch {
      // keep checking
    }
  }
  return '1.0.0';
}

function sendJson(res, status, payload) {
  const body = JSON.stringify(payload);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
  });
  res.end(body);
}

function readRequestBody(req, limitBytes = 256 * 1024) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let total = 0;
    req.on('data', (chunk) => {
      total += chunk.length;
      if (total > limitBytes) {
        reject(new Error('Request body too large'));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => resolve(Buffer.concat(chunks)));
    req.on('error', reject);
  });
}

function matchesRoutes(routes, method, subpath) {
  const upper = method.toUpperCase();
  return routes.some((rule) => rule.methods.includes(upper) && rule.pattern.test(subpath));
}

export function createServer(options = {}) {
  const distDir = options.distDir ?? path.join(__dirname, 'dist');
  const defaultServerUrl = normalizeBaseUrl(options.bookorbitUrl ?? process.env.BOOKORBIT_URL ?? '');
  const serverApiKey = (options.bookorbitApiKey ?? process.env.BOOKORBIT_API_KEY ?? '').trim();
  const refractBaseUrl = normalizeBaseUrl(options.refractBaseUrl ?? 'https://getrefract.app') ?? 'https://getrefract.app';
  const serverRefractKey = (options.refractApiKey ?? process.env.REFRACT_API_KEY ?? '').trim();
  const steamSearchBaseUrl = normalizeBaseUrl(options.steamSearchBaseUrl ?? 'https://store.steampowered.com') ?? 'https://store.steampowered.com';
  const steamCdnBaseUrl = normalizeBaseUrl(options.steamCdnBaseUrl ?? 'https://shared.fastly.steamstatic.com') ?? 'https://shared.fastly.steamstatic.com';
  const artworkCache = new Map();
  const inflightArtwork = new Map();
  const ARTWORK_CACHE_LIMIT = 2000;
  const rawAllowCustom = options.allowCustomServer ?? process.env.ALLOW_CUSTOM_SERVER;
  const allowCustomServer =
    rawAllowCustom === undefined || rawAllowCustom === ''
      ? !defaultServerUrl
      : String(rawAllowCustom).toLowerCase() === 'true';
  const version = options.version ?? readAppVersion();

  const server = http.createServer(async (req, res) => {
    try {
      const reqUrl = new URL(req.url ?? '/', 'http://127.0.0.1');
      const pathname = reqUrl.pathname;
      const method = (req.method ?? 'GET').toUpperCase();

      if (pathname === '/api/health' && method === 'GET') {
        sendJson(res, 200, { ok: true, version });
        return;
      }

      if (pathname === '/api/config' && method === 'GET') {
        sendJson(res, 200, {
          defaultServerUrl,
          allowCustomServer,
          serverHasApiKey: Boolean(serverApiKey),
          serverHasRefractKey: Boolean(serverRefractKey),
          version,
        });
        return;
      }

      if (pathname === '/api/artwork/game' && method === 'GET') {
        const rawTitle = (reqUrl.searchParams.get('title') ?? '').trim();
        if (!rawTitle) {
          sendJson(res, 400, { url: null, error: 'Missing title parameter.' });
          return;
        }
        const normalizeTitle = (s) =>
          s
            .toLowerCase()
            .replace(/[^a-z0-9 ]/g, '')
            .replace(/\s+/g, ' ')
            .trim();
        const cacheKey = normalizeTitle(rawTitle);
        if (!cacheKey) {
          sendJson(res, 200, { url: null });
          return;
        }
        if (artworkCache.has(cacheKey)) {
          res.writeHead(200, {
            'Content-Type': 'application/json; charset=utf-8',
            'Cache-Control': 'public, max-age=86400',
          });
          res.end(JSON.stringify({ url: artworkCache.get(cacheKey) }));
          return;
        }

        let lookup = inflightArtwork.get(cacheKey);
        if (!lookup) {
          lookup = (async () => {
            let resolvedUrl = null;
            try {
              const searchUrl = new URL(`${steamSearchBaseUrl}/api/storesearch/`);
              searchUrl.searchParams.set('term', rawTitle);
              searchUrl.searchParams.set('l', 'english');
              searchUrl.searchParams.set('cc', 'US');
              const searchRes = await fetch(searchUrl, { headers: { accept: 'application/json' } });
              if (searchRes.ok) {
                const payload = await searchRes.json();
                const items = Array.isArray(payload?.items) ? payload.items : [];
                const best = items.find((it) => normalizeTitle(String(it?.name ?? '')) === cacheKey) ?? items[0];
                if (best && best.id !== undefined && best.id !== null) {
                  const id = encodeURIComponent(String(best.id));
                  const candidates = [
                    `${steamCdnBaseUrl}/store_item_assets/steam/apps/${id}/library_600x900.jpg`,
                    `${steamCdnBaseUrl}/store_item_assets/steam/apps/${id}/header.jpg`,
                  ];
                  if (best.tiny_image && typeof best.tiny_image === 'string') {
                    candidates.push(best.tiny_image);
                  }
                  for (const candidate of candidates) {
                    try {
                      const headRes = await fetch(candidate, { method: 'HEAD' });
                      if (headRes.ok) {
                        resolvedUrl = candidate;
                        break;
                      }
                    } catch {
                      // try next candidate
                    }
                  }
                }
              }
            } catch {
              // leave null on network error
            }
            if (artworkCache.size >= ARTWORK_CACHE_LIMIT) {
              const oldest = artworkCache.keys().next().value;
              if (oldest !== undefined) artworkCache.delete(oldest);
            }
            artworkCache.set(cacheKey, resolvedUrl);
            return resolvedUrl;
          })().finally(() => {
            inflightArtwork.delete(cacheKey);
          });
          inflightArtwork.set(cacheKey, lookup);
        }

        const resolvedUrl = await lookup;
        res.writeHead(200, {
          'Content-Type': 'application/json; charset=utf-8',
          'Cache-Control': 'public, max-age=86400',
        });
        res.end(JSON.stringify({ url: resolvedUrl }));
        return;
      }

      if (pathname.startsWith('/api/refract/')) {
        const subpath = pathname.slice('/api/refract/'.length);
        if (!matchesRoutes(REFRACT_ALLOWED_ROUTES, method, subpath)) {
          sendJson(res, 403, {
            title: 'Blocked endpoint',
            status: 403,
            code: 'ORBITPILE_REFRACT_ROUTE_BLOCKED',
            detail: 'This Refract endpoint is not allowed by the OrbitPILE proxy.',
          });
          return;
        }

        const upstreamUrl = new URL(`${refractBaseUrl}/v1/${subpath}`);
        upstreamUrl.search = reqUrl.search;

        const upstreamHeaders = {
          accept: 'application/json',
        };
        if (req.headers['content-type']) {
          upstreamHeaders['content-type'] = String(req.headers['content-type']);
        }
        if (req.headers['if-none-match']) {
          upstreamHeaders['if-none-match'] = String(req.headers['if-none-match']);
        }

        const clientAuth = req.headers['authorization'];
        if (typeof clientAuth === 'string' && clientAuth.trim()) {
          upstreamHeaders['authorization'] = clientAuth.trim();
        } else if (serverRefractKey) {
          upstreamHeaders['authorization'] = `Bearer ${serverRefractKey}`;
        }

        let body;
        if (method !== 'GET' && method !== 'HEAD' && method !== 'DELETE') {
          const raw = await readRequestBody(req);
          if (raw.length > 0) body = raw;
        }

        let upstreamResponse;
        try {
          upstreamResponse = await fetch(upstreamUrl, {
            method,
            headers: upstreamHeaders,
            body,
          });
        } catch (err) {
          sendJson(res, 502, {
            title: 'Upstream unreachable',
            status: 502,
            code: 'ORBITPILE_REFRACT_UNREACHABLE',
            detail: err instanceof Error ? err.message : 'Unable to reach Refract API.',
          });
          return;
        }

        const responseHeaders = {
          'Cache-Control': 'no-store',
        };
        const contentType = upstreamResponse.headers.get('content-type');
        if (contentType) responseHeaders['Content-Type'] = contentType;
        const etag = upstreamResponse.headers.get('etag');
        if (etag) responseHeaders['ETag'] = etag;
        if (upstreamResponse.status === 304) {
          res.writeHead(304, responseHeaders);
          res.end();
          return;
        }
        const arrayBuffer = await upstreamResponse.arrayBuffer();
        res.writeHead(upstreamResponse.status, responseHeaders);
        res.end(Buffer.from(arrayBuffer));
        return;
      }

      if (pathname.startsWith('/api/bookorbit/')) {
        const subpath = pathname.slice('/api/bookorbit/'.length);
        if (!matchesRoutes(ALLOWED_ROUTES, method, subpath)) {
          sendJson(res, 403, {
            message: 'This BookOrbit endpoint is not allowed by the OrbitPILE proxy.',
            errorCode: 'ORBITPILE_ROUTE_BLOCKED',
          });
          return;
        }

        const requestedTarget = req.headers['x-bookorbit-url'];
        let baseUrl = defaultServerUrl;
        if (typeof requestedTarget === 'string' && requestedTarget.trim()) {
          const normalized = normalizeBaseUrl(requestedTarget);
          if (!normalized) {
            sendJson(res, 400, { message: 'Invalid X-BookOrbit-URL header.' });
            return;
          }
          if (!allowCustomServer && normalized !== defaultServerUrl) {
            sendJson(res, 403, {
              message: 'This OrbitPILE instance is locked to its configured BookOrbit server.',
              errorCode: 'ORBITPILE_SERVER_LOCKED',
            });
            return;
          }
          baseUrl = normalized;
        }

        if (!baseUrl) {
          sendJson(res, 400, { message: 'No BookOrbit server URL provided.' });
          return;
        }

        const upstreamUrl = new URL(`${baseUrl}/api/v1/${subpath}`);
        upstreamUrl.search = reqUrl.search;

        const upstreamHeaders = {};
        if (req.headers['accept']) {
          upstreamHeaders['accept'] = String(req.headers['accept']);
        }
        if (req.headers['content-type']) {
          upstreamHeaders['content-type'] = String(req.headers['content-type']);
        }
        if (req.headers['if-none-match']) {
          upstreamHeaders['if-none-match'] = String(req.headers['if-none-match']);
        }

        const clientApiKey = req.headers['x-api-key'];
        const clientAuth = req.headers['authorization'];
        if (typeof clientApiKey === 'string' && clientApiKey.trim()) {
          upstreamHeaders['x-api-key'] = clientApiKey.trim();
        } else if (typeof clientAuth === 'string' && clientAuth.trim()) {
          upstreamHeaders['authorization'] = clientAuth.trim();
        } else if (serverApiKey && baseUrl === defaultServerUrl) {
          upstreamHeaders['x-api-key'] = serverApiKey;
        }

        let body;
        if (method !== 'GET' && method !== 'HEAD' && method !== 'DELETE') {
          const raw = await readRequestBody(req);
          if (raw.length > 0) body = raw;
        }

        let upstreamResponse;
        try {
          upstreamResponse = await fetch(upstreamUrl, {
            method,
            headers: upstreamHeaders,
            body,
          });
        } catch (err) {
          sendJson(res, 502, {
            message: err instanceof Error ? err.message : 'Unable to reach BookOrbit server.',
          });
          return;
        }

        const responseHeaders = {
          'Cache-Control': upstreamResponse.headers.get('cache-control') ?? 'no-store',
        };
        const contentType = upstreamResponse.headers.get('content-type');
        if (contentType) responseHeaders['Content-Type'] = contentType;
        const etag = upstreamResponse.headers.get('etag');
        if (etag) responseHeaders['ETag'] = etag;

        const arrayBuffer = await upstreamResponse.arrayBuffer();
        res.writeHead(upstreamResponse.status, responseHeaders);
        res.end(Buffer.from(arrayBuffer));
        return;
      }

      if (method !== 'GET' && method !== 'HEAD') {
        sendJson(res, 405, { message: 'Method Not Allowed' });
        return;
      }

      // Static file serving with safe path resolution and SPA fallback
      const decodedPath = decodeURIComponent(pathname);
      const safeRelative = path.normalize(decodedPath).replace(/^(\.\.(\/|\\|$))+/, '');
      let filePath = path.join(distDir, safeRelative);

      if (!filePath.startsWith(distDir)) {
        res.writeHead(403);
        res.end('Forbidden');
        return;
      }

      if (fs.existsSync(filePath) && fs.statSync(filePath).isDirectory()) {
        filePath = path.join(filePath, 'index.html');
      }

      if (!fs.existsSync(filePath)) {
        if (path.extname(decodedPath)) {
          res.writeHead(404);
          res.end('Not found');
          return;
        }
        filePath = path.join(distDir, 'index.html');
      }

      if (!fs.existsSync(filePath)) {
        sendJson(res, 503, { message: 'Frontend build missing. Run npm run build in web/.' });
        return;
      }

      const ext = path.extname(filePath).toLowerCase();
      const isHashedAsset = decodedPath.startsWith('/assets/');
      res.writeHead(200, {
        'Content-Type': MIME_TYPES[ext] ?? 'application/octet-stream',
        'Cache-Control': isHashedAsset ? 'public, max-age=31536000, immutable' : 'no-cache',
      });
      if (method === 'HEAD') {
        res.end();
        return;
      }
      fs.createReadStream(filePath).pipe(res);
    } catch (err) {
      sendJson(res, 500, {
        message: err instanceof Error ? err.message : 'Unexpected server error',
      });
    }
  });

  return server;
}

if (process.argv[1] && path.resolve(process.argv[1]) === __filename) {
  const port = Number(process.env.PORT ?? 8080);
  const host = process.env.HOST ?? '0.0.0.0';
  const server = createServer();
  server.listen(port, host, () => {
    console.log(`OrbitPILE web server listening on http://${host}:${port}`);
  });
}
