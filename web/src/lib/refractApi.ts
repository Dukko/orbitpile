import { breakdownKey, starsFromRefractValue, type MediaItem, type ModuleRating } from './modules';

export interface RefractConnectionSettings {
  authKind: 'apiKey' | 'serverKey';
  token: string;
  username?: string | null;
  displayName?: string | null;
  scopes: string[];
}

export interface RefractMember {
  id: string;
  username: string | null;
  display_name: string | null;
  credential?: { scopes: string[] };
}

interface RefractProblem {
  title?: string;
  status?: number;
  code?: string;
  detail?: string;
}

const PALETTES = [
  { spine: '#E0523E', base: '#1F4E8C', accent: '#F4C26B', ink: '#F6F1E7' },
  { spine: '#1F4E8C', base: '#C94C38', accent: '#F7E6C4', ink: '#FFFDF8' },
  { spine: '#D9961A', base: '#28665A', accent: '#E9D9A9', ink: '#F7F5EE' },
  { spine: '#E0523E', base: '#2E3557', accent: '#F2A68D', ink: '#F7F3EB' },
  { spine: '#28665A', base: '#B56A2B', accent: '#F6E5B8', ink: '#FFFDF8' },
];

function paletteFor(title: string) {
  let hash = 0;
  for (let i = 0; i < title.length; i += 1) {
    hash = (hash * 31 + title.charCodeAt(i)) | 0;
  }
  return PALETTES[Math.abs(hash) % PALETTES.length];
}

function buildHeaders(conn: Pick<RefractConnectionSettings, 'authKind' | 'token'>, jsonBody = false): HeadersInit {
  const headers: Record<string, string> = { Accept: 'application/json' };
  if (conn.authKind === 'apiKey' && conn.token.trim()) {
    headers.Authorization = `Bearer ${conn.token.trim()}`;
  }
  if (jsonBody) {
    headers['Content-Type'] = 'application/json';
  }
  return headers;
}

async function parseError(res: Response): Promise<Error> {
  let problem: RefractProblem = {};
  try {
    problem = (await res.json()) as RefractProblem;
  } catch {
    // non-json
  }
  if (res.status === 401) {
    return new Error('Refract rejected that key. Double-check your rfk_ personal key and try again.');
  }
  if (res.status === 403) {
    const scope = problem.detail || problem.title || 'required';
    return new Error(`This Refract key is missing the ${scope} scope.`);
  }
  if (res.status === 429) {
    return new Error('Refract rate-limited this request. Wait a moment and try again.');
  }
  return new Error(problem.detail || problem.title || `Refract returned HTTP ${res.status}.`);
}

export async function fetchRefractMe(conn: Pick<RefractConnectionSettings, 'authKind' | 'token'>): Promise<RefractMember> {
  const res = await fetch('/api/refract/me', { headers: buildHeaders(conn) });
  if (!res.ok) throw await parseError(res);
  return (await res.json()) as RefractMember;
}

export async function checkRefractChangesHead(
  conn: Pick<RefractConnectionSettings, 'authKind' | 'token'>,
  etag?: string | null
): Promise<{ changed: boolean; etag: string | null }> {
  const headers: Record<string, string> = { ...(buildHeaders(conn) as Record<string, string>) };
  if (etag) headers['If-None-Match'] = etag;
  const res = await fetch('/api/refract/changes/head', { headers });
  if (res.status === 304) {
    return { changed: false, etag: res.headers.get('etag') ?? etag ?? null };
  }
  if (!res.ok) throw await parseError(res);
  return { changed: true, etag: res.headers.get('etag') };
}

interface RefractMovieLibraryItem {
  is_anime?: boolean;
  ids: { refract: string; imdb?: string | null };
  title: string | null;
  original_title: string | null;
  year: number | null;
  updated_at?: string;
}

interface RefractLibraryPage {
  data: RefractMovieLibraryItem[];
  next_cursor?: string | null;
  has_more?: boolean;
}

interface RefractHistoryPage {
  data: Array<{
    movie: { ids: { refract: string } };
    watched_at: { local: string } | null;
  }>;
  next_cursor?: string | null;
  has_more?: boolean;
}

interface RefractRatingsPage {
  data: Array<{
    value: number;
    work: { ids: { refract: string } } | null;
  }>;
  next_cursor?: string | null;
  has_more?: boolean;
}

export async function fetchRefractMovies(
  conn: RefractConnectionSettings,
  savedBreakdowns: Record<string, ModuleRating>
): Promise<MediaItem[]> {
  const fetchMovies = async (): Promise<RefractMovieLibraryItem[]> => {
    const out: RefractMovieLibraryItem[] = [];
    let cursor: string | null = null;
    for (let page = 0; page < 15; page += 1) {
      const qs = new URLSearchParams({ type: 'movie', status: 'completed', limit: '200' });
      if (cursor) qs.set('cursor', cursor);
      const libRes = await fetch(`/api/refract/library?${qs.toString()}`, {
        headers: buildHeaders(conn),
      });
      if (!libRes.ok) throw await parseError(libRes);
      const libPage = (await libRes.json()) as RefractLibraryPage;
      out.push(...libPage.data);
      if (libPage.has_more && libPage.next_cursor) cursor = libPage.next_cursor;
      else break;
    }
    return out;
  };

  const fetchWatchedDates = async (): Promise<Record<string, string>> => {
    const out: Record<string, string> = {};
    let historyCursor: string | null = null;
    try {
      for (let page = 0; page < 10; page += 1) {
        const qs = new URLSearchParams({ limit: '200' });
        if (historyCursor) qs.set('cursor', historyCursor);
        const histRes = await fetch(`/api/refract/history/movies?${qs.toString()}`, { headers: buildHeaders(conn) });
        if (!histRes.ok) break;
        const histPage = (await histRes.json()) as RefractHistoryPage;
        for (const play of histPage.data) {
          const id = play.movie?.ids?.refract;
          const local = play.watched_at?.local;
          if (id && local && (!out[id] || local > out[id])) {
            out[id] = local;
          }
        }
        if (histPage.has_more && histPage.next_cursor) historyCursor = histPage.next_cursor;
        else break;
      }
    } catch {
      // best-effort
    }
    return out;
  };

  const fetchMovieRatings = async (): Promise<Record<string, number>> => {
    const out: Record<string, number> = {};
    let ratingCursor: string | null = null;
    try {
      for (let page = 0; page < 10; page += 1) {
        const qs = new URLSearchParams({ target: 'movie', limit: '200' });
        if (ratingCursor) qs.set('cursor', ratingCursor);
        const ratRes = await fetch(`/api/refract/ratings?${qs.toString()}`, { headers: buildHeaders(conn) });
        if (!ratRes.ok) break;
        const ratPage = (await ratRes.json()) as RefractRatingsPage;
        for (const item of ratPage.data) {
          const id = item.work?.ids?.refract;
          if (id) out[id] = item.value;
        }
        if (ratPage.has_more && ratPage.next_cursor) ratingCursor = ratPage.next_cursor;
        else break;
      }
    } catch {
      // best-effort
    }
    return out;
  };

  const [allMovies, watchedDates, remoteRatings] = await Promise.all([
    fetchMovies(),
    fetchWatchedDates(),
    fetchMovieRatings(),
  ]);

  const sortedMovies = [...allMovies].sort((a, b) => {
    const aKey = watchedDates[a.ids.refract] || a.updated_at || '';
    const bKey = watchedDates[b.ids.refract] || b.updated_at || '';
    if (aKey !== bKey) return aKey < bKey ? 1 : -1;
    const aTitle = a.title || a.original_title || '';
    const bTitle = b.title || b.original_title || '';
    return aTitle.localeCompare(bTitle);
  });

  return sortedMovies.map((entry) => {
    const refractId = entry.ids.refract;
    const remoteVal = remoteRatings[refractId];
    const stars = remoteVal !== undefined ? starsFromRefractValue(remoteVal) : null;
    const localBreakdown = stars !== null ? savedBreakdowns[breakdownKey('movies', refractId)] ?? null : null;
    const title = entry.title || entry.original_title || 'Untitled Movie';
    const pal = paletteFor(title);
    const chips: string[] = [];
    if (entry.year) chips.push(String(entry.year));
    if (entry.is_anime) chips.push('Anime');
    const rawDate = watchedDates[refractId] ?? entry.updated_at;

    return {
      id: `refract-movie-${refractId}`,
      moduleId: 'movies',
      title,
      subtitle: entry.year ? String(entry.year) : 'Refract Movie',
      metadataChips: chips,
      completedOn: rawDate ? rawDate.slice(0, 10) : null,
      mediaKind: 'movie',
      existingStars: stars,
      rating: localBreakdown,
      refractId,
      coverImageURL: entry.ids.imdb
        ? `https://images.metahub.space/poster/medium/${encodeURIComponent(entry.ids.imdb)}/img`
        : null,
      demoCoverStyle: {
        spineHex: pal.spine,
        baseHex: pal.base,
        accentHex: pal.accent,
        inkHex: pal.ink,
        badgeText: entry.is_anime ? 'Anime' : 'Movie',
      },
    };
  });
}

interface RefractGamesLibraryItem {
  ids: { refract: string };
  title: string | null;
  original_title: string | null;
  year: number | null;
  status?: string;
  rating?: number | null;
  last_played_at: string | null;
  updated_at?: string;
  play: {
    playtime_minutes?: number | null;
    platforms?: Array<{ name?: string | null; abbreviation?: string | null }>;
    finished_on?: { local: string } | null;
    updated_at?: string;
  } | null;
}

interface RefractGamesLibraryPage {
  data: RefractGamesLibraryItem[];
  next_cursor?: string | null;
  has_more?: boolean;
}

interface RefractGameRatingsPage {
  data: Array<{
    game: { ids: { refract: string } };
    value: number;
  }>;
  next_cursor?: string | null;
  has_more?: boolean;
}

const PLAYED_GAME_STATUSES = new Set(['in_progress', 'completed', 'on_hold', 'dropped']);

function gameRecencyKey(entry: RefractGamesLibraryItem): string {
  return (
    entry.last_played_at ||
    entry.play?.finished_on?.local ||
    entry.play?.updated_at ||
    entry.updated_at ||
    ''
  );
}

function gameBadgeText(status?: string): string {
  switch (status) {
    case 'in_progress':
      return 'Playing';
    case 'completed':
      return 'Played';
    case 'on_hold':
      return 'On Hold';
    case 'dropped':
      return 'Dropped';
    default:
      return 'Game';
  }
}

export async function fetchRefractGames(
  conn: RefractConnectionSettings,
  savedBreakdowns: Record<string, ModuleRating>
): Promise<MediaItem[]> {
  const fetchGames = async (): Promise<RefractGamesLibraryItem[]> => {
    const out: RefractGamesLibraryItem[] = [];
    let cursor: string | null = null;
    for (let page = 0; page < 20; page += 1) {
      const qs = new URLSearchParams({ limit: '200' });
      if (cursor) qs.set('cursor', cursor);
      const libRes = await fetch(`/api/refract/games/library?${qs.toString()}`, {
        headers: buildHeaders(conn),
      });
      if (!libRes.ok) throw await parseError(libRes);
      const libPage = (await libRes.json()) as RefractGamesLibraryPage;
      out.push(...libPage.data);
      if (libPage.has_more && libPage.next_cursor) cursor = libPage.next_cursor;
      else break;
    }
    return out;
  };

  const fetchGameRatings = async (): Promise<Record<string, number>> => {
    const out: Record<string, number> = {};
    let ratingCursor: string | null = null;
    try {
      for (let page = 0; page < 10; page += 1) {
        const qs = new URLSearchParams({ limit: '200' });
        if (ratingCursor) qs.set('cursor', ratingCursor);
        const ratRes = await fetch(`/api/refract/ratings/games?${qs.toString()}`, {
          headers: buildHeaders(conn),
        });
        if (!ratRes.ok) break;
        const ratPage = (await ratRes.json()) as RefractGameRatingsPage;
        for (const item of ratPage.data) {
          out[item.game.ids.refract] = item.value;
        }
        if (ratPage.has_more && ratPage.next_cursor) ratingCursor = ratPage.next_cursor;
        else break;
      }
    } catch {
      // best-effort
    }
    return out;
  };

  const [allGames, remoteRatings] = await Promise.all([fetchGames(), fetchGameRatings()]);

  const filtered = allGames.filter((entry) => {
    if (entry.last_played_at) return true;
    if ((entry.play?.playtime_minutes ?? 0) > 0) return true;
    if (PLAYED_GAME_STATUSES.has(entry.status ?? '')) return true;
    if (entry.rating != null || remoteRatings[entry.ids.refract] !== undefined) return true;
    return false;
  });

  const sorted = [...filtered].sort((a, b) => {
    const aKey = gameRecencyKey(a);
    const bKey = gameRecencyKey(b);
    if (aKey !== bKey) return aKey < bKey ? 1 : -1;
    const aMin = a.play?.playtime_minutes ?? 0;
    const bMin = b.play?.playtime_minutes ?? 0;
    if (aMin !== bMin) return bMin - aMin;
    const aTitle = a.title || a.original_title || '';
    const bTitle = b.title || b.original_title || '';
    return aTitle.localeCompare(bTitle);
  });

  return sorted.map((entry) => {
    const refractId = entry.ids.refract;
    const remoteVal = entry.rating ?? remoteRatings[refractId];
    const stars = remoteVal !== undefined && remoteVal !== null ? starsFromRefractValue(remoteVal) : null;
    const localBreakdown = stars !== null ? savedBreakdowns[breakdownKey('games', refractId)] ?? null : null;
    const title = entry.title || entry.original_title || 'Untitled Game';
    const pal = paletteFor(title);
    const chips: string[] = [];
    const mins = entry.play?.playtime_minutes ?? 0;
    if (mins >= 60) chips.push(`${Math.floor(mins / 60)} hr`);
    else if (mins > 0) chips.push(`${mins} min`);
    const platform = entry.play?.platforms?.[0];
    const platLabel = platform?.abbreviation || platform?.name;
    if (platLabel) chips.push(platLabel);
    if (entry.year) chips.push(String(entry.year));
    const recency = gameRecencyKey(entry);

    return {
      id: `refract-game-${refractId}`,
      moduleId: 'games',
      title,
      subtitle: platform?.name || platLabel || (entry.year ? String(entry.year) : 'Refract Game'),
      metadataChips: chips.slice(0, 3),
      completedOn: recency ? recency.slice(0, 10) : null,
      mediaKind: 'game',
      existingStars: stars,
      rating: localBreakdown,
      refractId,
      demoCoverStyle: {
        spineHex: pal.spine,
        baseHex: pal.base,
        accentHex: pal.accent,
        inkHex: pal.ink,
        badgeText: gameBadgeText(entry.status),
      },
    };
  });
}

export async function saveRefractRating(
  conn: RefractConnectionSettings,
  moduleId: 'movies' | 'games',
  refractId: string,
  value: number
): Promise<void> {
  const clamped = Math.min(10, Math.max(1, Math.round(value)));
  const res = await fetch(`/api/refract/ratings/${moduleId}/${encodeURIComponent(refractId)}`, {
    method: 'PUT',
    headers: buildHeaders(conn, true),
    body: JSON.stringify({ value: clamped }),
  });
  if (!res.ok) throw await parseError(res);
}

export async function deleteRefractRating(
  conn: RefractConnectionSettings,
  moduleId: 'movies' | 'games',
  refractId: string
): Promise<void> {
  const res = await fetch(`/api/refract/ratings/${moduleId}/${encodeURIComponent(refractId)}`, {
    method: 'DELETE',
    headers: buildHeaders(conn),
  });
  if (!res.ok) throw await parseError(res);
}
