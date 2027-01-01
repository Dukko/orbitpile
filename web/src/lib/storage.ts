import type { ConnectionSettings } from './api';
import type { CawpileDraft, ReadingHistoryItem } from './demoBooks';
import type { MediaItem, ModuleDraft, ModuleRating, RatingModuleId } from './modules';
import type { RefractConnectionSettings } from './refractApi';

export type ThemePref = 'auto' | 'light' | 'dark';

export interface UserPrefs {
  theme: ThemePref;
  hapticsEnabled: boolean;
  showVibeHelperByDefault: boolean;
}

const KEYS = {
  drafts: 'orbitpile.drafts.v1',
  connection: 'orbitpile.connection.v1',
  prefs: 'orbitpile.prefs.v1',
  seededDemo: 'orbitpile.seededDemo.v1',
  enabledModules: 'orbitpile.enabledModules.v1',
  activeModule: 'orbitpile.activeModule.v1',
  moduleItems: 'orbitpile.moduleItems.v1',
  moduleDrafts: 'orbitpile.moduleDrafts.v1',
  seededModules: 'orbitpile.seededModules.v1',
  refractConn: 'orbitpile.refractConn.v1',
  refractBreakdowns: 'orbitpile.refractBreakdowns.v1',
  liveCache: 'orbitpile.liveCache.v1',
  artworkCache: 'orbitpile.artworkCache.v1',
};

export interface LiveCacheSnapshot {
  bookOrbitServerUrl?: string | null;
  bookOrbitItems?: ReadingHistoryItem[];
  bookOrbitSyncedAt?: string | null;
  refractUsername?: string | null;
  refractMovies?: MediaItem[];
  refractGames?: MediaItem[];
  refractSyncedAt?: string | null;
  refractETag?: string | null;
}

export const LIVE_CACHE_TTL_MS = 15 * 60 * 1000;

export function isCacheFresh(iso: string | null | undefined, ttlMs = LIVE_CACHE_TTL_MS): boolean {
  if (!iso) return false;
  const ts = Date.parse(iso);
  if (!Number.isFinite(ts)) return false;
  return Date.now() - ts < ttlMs;
}

export function loadLiveCache(): LiveCacheSnapshot {
  try {
    const raw = localStorage.getItem(KEYS.liveCache);
    if (!raw) return {};
    return JSON.parse(raw) as LiveCacheSnapshot;
  } catch {
    return {};
  }
}

export function saveLiveCache(patch: Partial<LiveCacheSnapshot>): LiveCacheSnapshot {
  const next: LiveCacheSnapshot = { ...loadLiveCache(), ...patch };
  try {
    localStorage.setItem(KEYS.liveCache, JSON.stringify(next));
  } catch {
    // ignore quota errors
  }
  return next;
}

export function clearBookOrbitCache(): void {
  saveLiveCache({ bookOrbitServerUrl: null, bookOrbitItems: [], bookOrbitSyncedAt: null });
}

export function clearRefractCache(): void {
  saveLiveCache({
    refractUsername: null,
    refractMovies: [],
    refractGames: [],
    refractSyncedAt: null,
    refractETag: null,
  });
}

export function loadArtworkUrlCache(): Record<string, string> {
  try {
    const raw = localStorage.getItem(KEYS.artworkCache);
    if (!raw) return {};
    return JSON.parse(raw) as Record<string, string>;
  } catch {
    return {};
  }
}

export function saveArtworkUrlCache(cache: Record<string, string>): void {
  try {
    localStorage.setItem(KEYS.artworkCache, JSON.stringify(cache));
  } catch {
    // ignore quota errors
  }
}

const VALID_MODULES: RatingModuleId[] = ['books', 'movies', 'games'];

export function loadDrafts(): Record<number, CawpileDraft> {
  try {
    const raw = localStorage.getItem(KEYS.drafts);
    if (!raw) return {};
    const parsed = JSON.parse(raw) as Record<string, CawpileDraft>;
    const out: Record<number, CawpileDraft> = {};
    for (const [k, v] of Object.entries(parsed)) {
      const id = Number(k);
      if (Number.isInteger(id)) out[id] = v;
    }
    return out;
  } catch {
    return {};
  }
}

export function saveDrafts(drafts: Record<number, CawpileDraft>): void {
  try {
    localStorage.setItem(KEYS.drafts, JSON.stringify(drafts));
  } catch {
    // ignore quota errors
  }
}

export function loadConnection(): ConnectionSettings | null {
  try {
    const raw = localStorage.getItem(KEYS.connection);
    if (!raw) return null;
    return JSON.parse(raw) as ConnectionSettings;
  } catch {
    return null;
  }
}

export function saveConnection(conn: ConnectionSettings | null): void {
  try {
    if (!conn) localStorage.removeItem(KEYS.connection);
    else localStorage.setItem(KEYS.connection, JSON.stringify(conn));
  } catch {
    // ignore
  }
}

export function loadEnabledModules(): RatingModuleId[] {
  try {
    const raw = localStorage.getItem(KEYS.enabledModules);
    if (!raw) return ['books'];
    const parsed = JSON.parse(raw) as string[];
    const filtered = VALID_MODULES.filter((id) => parsed.includes(id));
    return filtered.length > 0 ? filtered : ['books'];
  } catch {
    return ['books'];
  }
}

export function saveEnabledModules(ids: RatingModuleId[]): void {
  try {
    localStorage.setItem(KEYS.enabledModules, JSON.stringify(ids));
  } catch {
    // ignore
  }
}

export function loadActiveModule(enabled: RatingModuleId[]): RatingModuleId {
  try {
    const raw = localStorage.getItem(KEYS.activeModule) as RatingModuleId | null;
    if (raw && enabled.includes(raw)) return raw;
  } catch {
    // ignore
  }
  return enabled[0] ?? 'books';
}

export function saveActiveModule(id: RatingModuleId): void {
  try {
    localStorage.setItem(KEYS.activeModule, id);
  } catch {
    // ignore
  }
}

export function loadLocalModuleItems(): Partial<Record<RatingModuleId, MediaItem[]>> {
  try {
    const raw = localStorage.getItem(KEYS.moduleItems);
    if (!raw) return {};
    return JSON.parse(raw) as Partial<Record<RatingModuleId, MediaItem[]>>;
  } catch {
    return {};
  }
}

export function saveLocalModuleItems(items: Partial<Record<RatingModuleId, MediaItem[]>>): void {
  try {
    localStorage.setItem(KEYS.moduleItems, JSON.stringify(items));
  } catch {
    // ignore
  }
}

export function loadModuleDrafts(): Record<string, ModuleDraft> {
  try {
    const raw = localStorage.getItem(KEYS.moduleDrafts);
    if (!raw) return {};
    return JSON.parse(raw) as Record<string, ModuleDraft>;
  } catch {
    return {};
  }
}

export function saveModuleDrafts(drafts: Record<string, ModuleDraft>): void {
  try {
    localStorage.setItem(KEYS.moduleDrafts, JSON.stringify(drafts));
  } catch {
    // ignore
  }
}

export function loadSeededModules(): string[] {
  try {
    const raw = localStorage.getItem(KEYS.seededModules);
    if (!raw) return [];
    return JSON.parse(raw) as string[];
  } catch {
    return [];
  }
}

export function saveSeededModules(ids: string[]): void {
  try {
    localStorage.setItem(KEYS.seededModules, JSON.stringify(ids));
  } catch {
    // ignore
  }
}

export function loadRefractConnection(): RefractConnectionSettings | null {
  try {
    const raw = localStorage.getItem(KEYS.refractConn);
    if (!raw) return null;
    return JSON.parse(raw) as RefractConnectionSettings;
  } catch {
    return null;
  }
}

export function saveRefractConnection(conn: RefractConnectionSettings | null): void {
  try {
    if (!conn) localStorage.removeItem(KEYS.refractConn);
    else localStorage.setItem(KEYS.refractConn, JSON.stringify(conn));
  } catch {
    // ignore
  }
}

export function loadRefractBreakdowns(): Record<string, ModuleRating> {
  try {
    const raw = localStorage.getItem(KEYS.refractBreakdowns);
    if (!raw) return {};
    return JSON.parse(raw) as Record<string, ModuleRating>;
  } catch {
    return {};
  }
}

export function saveRefractBreakdowns(data: Record<string, ModuleRating>): void {
  try {
    localStorage.setItem(KEYS.refractBreakdowns, JSON.stringify(data));
  } catch {
    // ignore
  }
}

export function loadPrefs(): UserPrefs {
  try {
    const raw = localStorage.getItem(KEYS.prefs);
    if (!raw) return { theme: 'auto', hapticsEnabled: true, showVibeHelperByDefault: true };
    const parsed = JSON.parse(raw) as Partial<UserPrefs>;
    return {
      theme: parsed.theme === 'light' || parsed.theme === 'dark' ? parsed.theme : 'auto',
      hapticsEnabled: parsed.hapticsEnabled ?? true,
      showVibeHelperByDefault: parsed.showVibeHelperByDefault ?? true,
    };
  } catch {
    return { theme: 'auto', hapticsEnabled: true, showVibeHelperByDefault: true };
  }
}

export function savePrefs(prefs: UserPrefs): void {
  try {
    localStorage.setItem(KEYS.prefs, JSON.stringify(prefs));
  } catch {
    // ignore
  }
}

export function hasSeededDemo(): boolean {
  try {
    return localStorage.getItem(KEYS.seededDemo) === 'true';
  } catch {
    return false;
  }
}

export function markSeededDemo(): void {
  try {
    localStorage.setItem(KEYS.seededDemo, 'true');
  } catch {
    // ignore
  }
}

export function pulseHaptic(enabled: boolean, ms = 10): void {
  if (!enabled) return;
  if (typeof navigator !== 'undefined' && typeof navigator.vibrate === 'function') {
    navigator.vibrate(ms);
  }
}
