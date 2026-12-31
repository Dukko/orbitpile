import type { ConnectionSettings } from './api';
import type { CawpileDraft } from './demoBooks';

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
};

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
    if (!conn) {
      localStorage.removeItem(KEYS.connection);
    } else {
      localStorage.setItem(KEYS.connection, JSON.stringify(conn));
    }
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
