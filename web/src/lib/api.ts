import type { CawpileRating, SaveCawpileRequest } from './cawpile';
import type { ReadingHistoryItem } from './demoBooks';

export interface ServerConfig {
  defaultServerUrl: string | null;
  allowCustomServer: boolean;
  serverHasApiKey: boolean;
  serverHasRefractKey?: boolean;
  version: string;
}

export interface ConnectionSettings {
  serverUrl: string;
  authKind: 'apiKey' | 'bearer' | 'serverKey';
  token: string;
  username?: string;
  serverVersion?: string;
  supportsCawpile: boolean;
}

export interface AppInfoResponse {
  version?: string;
  features?: string[];
}

export interface ReadingHistoryPage {
  items: ReadingHistoryItem[];
  offset: number;
  limit: number;
  total: number;
}

export interface RatingSaveResponse {
  rating: number | null;
  ratingExact?: number | null;
  bookRatingChanged: boolean;
  cawpile?: CawpileRating | null;
}

export class BookOrbitApiError extends Error {
  constructor(
    message: string,
    public readonly code: 'unauthorized' | 'readOnly' | 'locked' | 'network' | 'server' = 'server',
    public readonly status = 0
  ) {
    super(message);
  }
}

export async function fetchServerConfig(): Promise<ServerConfig> {
  const res = await fetch('/api/config', { cache: 'no-store' });
  if (!res.ok) {
    return {
      defaultServerUrl: null,
      allowCustomServer: true,
      serverHasApiKey: false,
      serverHasRefractKey: false,
      version: '1.0.0',
    };
  }
  return (await res.json()) as ServerConfig;
}

function buildHeaders(conn: Pick<ConnectionSettings, 'serverUrl' | 'authKind' | 'token'>, includeJsonBody = false): HeadersInit {
  const headers: Record<string, string> = {
    Accept: 'application/json',
  };
  if (conn.serverUrl) {
    headers['X-BookOrbit-URL'] = conn.serverUrl;
  }
  if (conn.authKind === 'apiKey' && conn.token) {
    headers['X-API-Key'] = conn.token;
  } else if (conn.authKind === 'bearer' && conn.token) {
    headers['Authorization'] = `Bearer ${conn.token}`;
  }
  if (includeJsonBody) {
    headers['Content-Type'] = 'application/json';
  }
  return headers;
}

async function parseError(res: Response): Promise<BookOrbitApiError> {
  let message = '';
  let errorCode = '';
  try {
    const data = (await res.json()) as { message?: string; errorCode?: string };
    message = data.message ?? '';
    errorCode = data.errorCode ?? '';
  } catch {
    // non-JSON response
  }

  if (res.status === 401) {
    return new BookOrbitApiError('BookOrbit rejected those credentials. Double-check your API key or sign in again.', 'unauthorized', 401);
  }
  if (res.status === 403 && (errorCode === 'API_KEY_READ_ONLY' || message.toLowerCase().includes('read-only'))) {
    return new BookOrbitApiError(
      'This API key is read-only. Create a Read & Write key in BookOrbit so OrbitPILE can save CAWPILE ratings.',
      'readOnly',
      403
    );
  }
  if (res.status === 409 && message.toLowerCase().includes('lock')) {
    return new BookOrbitApiError("This book's rating is locked in BookOrbit metadata.", 'locked', 409);
  }
  return new BookOrbitApiError(message || `BookOrbit returned HTTP ${res.status}.`, 'server', res.status);
}

export async function loginWithPassword(serverUrl: string, username: string, password: string): Promise<{ accessToken: string }> {
  let res: Response;
  try {
    res = await fetch('/api/bookorbit/auth/login', {
      method: 'POST',
      headers: buildHeaders({ serverUrl, authKind: 'serverKey', token: '' }, true),
      body: JSON.stringify({ username, password }),
    });
  } catch (err) {
    throw new BookOrbitApiError(err instanceof Error ? err.message : 'Unable to reach OrbitPILE proxy.', 'network');
  }
  if (!res.ok) throw await parseError(res);
  return (await res.json()) as { accessToken: string };
}

export async function fetchAppInfo(conn: Pick<ConnectionSettings, 'serverUrl' | 'authKind' | 'token'>): Promise<AppInfoResponse> {
  let res: Response;
  try {
    res = await fetch('/api/bookorbit/app-info', { headers: buildHeaders(conn) });
  } catch (err) {
    throw new BookOrbitApiError(err instanceof Error ? err.message : 'Unable to reach BookOrbit.', 'network');
  }
  if (!res.ok) throw await parseError(res);
  return (await res.json()) as AppInfoResponse;
}

export async function fetchReadingHistory(
  conn: Pick<ConnectionSettings, 'serverUrl' | 'authKind' | 'token'>,
  limit = 150
): Promise<ReadingHistoryPage> {
  const qs = new URLSearchParams({ outcomes: 'completed', sort: 'newest', offset: '0', limit: String(limit) });
  let res: Response;
  try {
    res = await fetch(`/api/bookorbit/reading-history?${qs}`, { headers: buildHeaders(conn) });
  } catch (err) {
    throw new BookOrbitApiError(err instanceof Error ? err.message : 'Unable to reach BookOrbit.', 'network');
  }
  if (!res.ok) throw await parseError(res);
  return (await res.json()) as ReadingHistoryPage;
}

export async function saveCawpileRating(
  conn: ConnectionSettings,
  attemptId: number,
  bookId: number | null,
  payload: SaveCawpileRequest
): Promise<RatingSaveResponse> {
  let res: Response;
  try {
    res = await fetch(`/api/bookorbit/reading-history/${attemptId}/cawpile`, {
      method: 'PUT',
      headers: buildHeaders(conn, true),
      body: JSON.stringify(payload),
    });
  } catch (err) {
    throw new BookOrbitApiError(err instanceof Error ? err.message : 'Unable to reach BookOrbit.', 'network');
  }

  if (res.status === 404 && bookId !== null) {
    const fallback = await fetch(`/api/bookorbit/books/${bookId}/cawpile`, {
      method: 'PUT',
      headers: buildHeaders(conn, true),
      body: JSON.stringify(payload),
    });
    if (!fallback.ok) throw await parseError(fallback);
    const detail = (await fallback.json()) as { rating: number | null; ratingExact?: number | null; cawpile?: CawpileRating | null };
    return {
      rating: detail.rating,
      ratingExact: detail.ratingExact ?? null,
      bookRatingChanged: true,
      cawpile: detail.cawpile ?? null,
    };
  }

  if (!res.ok) throw await parseError(res);
  return (await res.json()) as RatingSaveResponse;
}

export async function deleteCawpileRating(conn: ConnectionSettings, attemptId: number): Promise<void> {
  const res = await fetch(`/api/bookorbit/reading-history/${attemptId}/cawpile`, {
    method: 'DELETE',
    headers: buildHeaders(conn),
  });
  if (!res.ok) throw await parseError(res);
}

const coverObjectUrls = new Map<string, string>();
const COVER_OBJECT_URL_LIMIT = 300;

export async function fetchCoverObjectUrl(
  conn: ConnectionSettings,
  bookId: number,
  coverVersion?: string | null
): Promise<string | null> {
  const key = `${conn.serverUrl}|${bookId}|${coverVersion ?? ''}`;
  const cached = coverObjectUrls.get(key);
  if (cached) return cached;

  const qs = coverVersion ? `?t=${encodeURIComponent(coverVersion)}` : '';
  try {
    const res = await fetch(`/api/bookorbit/books/${bookId}/thumbnail${qs}`, {
      headers: buildHeaders(conn),
    });
    if (!res.ok) return null;
    const blob = await res.blob();
    const url = URL.createObjectURL(blob);
    if (coverObjectUrls.size >= COVER_OBJECT_URL_LIMIT) {
      const oldestKey = coverObjectUrls.keys().next().value;
      if (oldestKey !== undefined) {
        const oldestUrl = coverObjectUrls.get(oldestKey);
        coverObjectUrls.delete(oldestKey);
        if (oldestUrl) URL.revokeObjectURL(oldestUrl);
      }
    }
    coverObjectUrls.set(key, url);
    return url;
  } catch {
    return null;
  }
}
