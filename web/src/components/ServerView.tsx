import React, { useState } from 'react';
import type { ConnectionSettings, ServerConfig } from '../lib/api';
import type { ModuleDefinition, RatingModuleId } from '../lib/modules';
import type { RefractConnectionSettings } from '../lib/refractApi';
import type { ThemePref, UserPrefs } from '../lib/storage';
import { AlertIcon, SealCheckIcon } from './Icons';
import { ModuleIcon } from './ModuleSwitcher';

interface ServerViewProps {
  allModules: ModuleDefinition[];
  enabledModuleIds: RatingModuleId[];
  moduleCounts: Record<RatingModuleId, number>;
  serverConfig: ServerConfig;
  connection: ConnectionSettings | null;
  refractConnection: RefractConnectionSettings | null;
  bookOrbitSyncedAt: string | null;
  refractSyncedAt: string | null;
  prefs: UserPrefs;
  banner: string | null;
  bookOrbitNotice: string | null;
  refractNotice: string | null;
  onClearBookOrbitNotice: () => void;
  onClearRefractNotice: () => void;
  onRefreshBooks: () => Promise<void>;
  onToggleModule: (id: RatingModuleId, enabled: boolean) => void;
  onConnectApiKey: (url: string, apiKey: string) => Promise<void>;
  onConnectLogin: (url: string, username: string, password: string) => Promise<void>;
  onConnectServerKey: (url: string) => Promise<void>;
  onDisconnect: () => void;
  onResetDemo: () => void;
  onConnectRefract: (apiKey: string, useServerKey: boolean) => Promise<void>;
  onRefreshRefract: () => Promise<void>;
  onDisconnectRefract: () => void;
  onResetLocalModule: (id: 'movies' | 'games') => void;
  onUpdatePrefs: (next: UserPrefs) => void;
}

export const ServerView: React.FC<ServerViewProps> = ({
  allModules,
  enabledModuleIds,
  moduleCounts,
  serverConfig,
  connection,
  refractConnection,
  bookOrbitSyncedAt,
  refractSyncedAt,
  prefs,
  banner,
  bookOrbitNotice,
  refractNotice,
  onClearBookOrbitNotice,
  onClearRefractNotice,
  onRefreshBooks,
  onToggleModule,
  onConnectApiKey,
  onConnectLogin,
  onConnectServerKey,
  onDisconnect,
  onResetDemo,
  onConnectRefract,
  onRefreshRefract,
  onDisconnectRefract,
  onResetLocalModule,
  onUpdatePrefs,
}) => {
  const lockedUrl = !serverConfig.allowCustomServer && serverConfig.defaultServerUrl ? serverConfig.defaultServerUrl : null;
  const [urlInput, setUrlInput] = useState(connection?.serverUrl || serverConfig.defaultServerUrl || '');
  const [authMode, setAuthMode] = useState<'apiKey' | 'login'>('apiKey');
  const [apiKey, setApiKey] = useState('');
  const [username, setUsername] = useState('');
  const [password, setPassword] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const [refractKey, setRefractKey] = useState('');
  const [refractBusy, setRefractBusy] = useState(false);
  const [refractError, setRefractError] = useState<string | null>(null);

  const booksEnabled = enabledModuleIds.includes('books');
  const mediaEnabled = enabledModuleIds.includes('movies') || enabledModuleIds.includes('games');
  const canWriteRefract = Boolean(refractConnection?.scopes.includes('ratings:write'));

  const handleConnect = async (e: React.FormEvent) => {
    e.preventDefault();
    setBusy(true);
    setError(null);
    onClearBookOrbitNotice();
    const targetUrl = lockedUrl ?? urlInput;
    try {
      if (serverConfig.serverHasApiKey && targetUrl === serverConfig.defaultServerUrl && authMode === 'apiKey' && !apiKey.trim()) {
        await onConnectServerKey(targetUrl);
      } else if (authMode === 'apiKey') {
        await onConnectApiKey(targetUrl, apiKey);
        setApiKey('');
      } else {
        await onConnectLogin(targetUrl, username, password);
        setPassword('');
      }
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to connect to BookOrbit.');
    } finally {
      setBusy(false);
    }
  };

  const handleConnectRefract = async (e: React.FormEvent) => {
    e.preventDefault();
    setRefractBusy(true);
    setRefractError(null);
    onClearRefractNotice();
    try {
      const useServerKey = Boolean(serverConfig.serverHasRefractKey && !refractKey.trim());
      await onConnectRefract(refractKey, useServerKey);
      setRefractKey('');
    } catch (err) {
      setRefractError(err instanceof Error ? err.message : 'Unable to connect to Refract.');
    } finally {
      setRefractBusy(false);
    }
  };

  return (
    <div>
      <div className="page-header">
        <h1 className="page-title">Settings</h1>
      </div>

      {banner && (
        <div className="banner success">
          <SealCheckIcon size={18} />
          <span>{banner}</span>
        </div>
      )}

      <section className="section-block" style={{ marginTop: 0 }}>
        <div className="section-header">
          <h2 className="section-title">Modules</h2>
        </div>
        <div className="zine-card" style={{ padding: '4px 14px' }}>
          {allModules.map((mod, idx) => {
            const enabled = enabledModuleIds.includes(mod.id);
            const lockedOn = enabled && enabledModuleIds.length === 1;
            return (
              <label
                key={mod.id}
                className="toggle-row"
                style={{
                  borderBottom: idx < allModules.length - 1 ? '1px solid var(--border)' : 'none',
                  padding: '8px 0',
                  opacity: lockedOn ? 0.8 : 1,
                }}
              >
                <span style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
                  <span className={`module-icon-box ${enabled ? 'on' : ''}`}>
                    <ModuleIcon id={mod.id} size={17} />
                  </span>
                  <span>
                    <strong style={{ display: 'block', fontSize: '0.96rem' }}>{mod.displayName}</strong>
                    <span style={{ display: 'block', fontSize: '0.78rem', color: 'var(--secondary-ink)' }}>
                      CAWPILE · 7 steps
                    </span>
                  </span>
                </span>
                <input
                  type="checkbox"
                  className="toggle-switch"
                  checked={enabled}
                  disabled={lockedOn}
                  onChange={(e) => onToggleModule(mod.id, e.target.checked)}
                />
              </label>
            );
          })}
        </div>
        <p style={{ margin: '8px 2px 0', fontSize: '0.8rem', color: 'var(--secondary-ink)' }}>
          Turn off any module you don't use to keep the app focused. Keep at least one module active.
        </p>
      </section>

      {booksEnabled && (
        <>
          <section className="section-block">
            <div className="section-header">
              <h2 className="section-title">Books Library</h2>
            </div>
            <div className="zine-card" style={{ padding: '4px 14px' }}>
              <div className="info-row">
                <span>Mode</span>
                <strong>{connection ? 'Live BookOrbit' : 'Demo Library'}</strong>
              </div>
              {connection ? (
                <>
                  <div className="info-row">
                    <span>Server</span>
                    <span style={{ color: 'var(--secondary-ink)', wordBreak: 'break-all', textAlign: 'right' }}>
                      {connection.serverUrl}
                    </span>
                  </div>
                  <div className="info-row">
                    <span>Auth</span>
                    <span>
                      {connection.authKind === 'serverKey'
                        ? 'Server API key'
                        : connection.authKind === 'apiKey'
                          ? 'API key'
                          : connection.username || 'Account'}
                    </span>
                  </div>
                  <div className="info-row">
                    <span>CAWPILE API</span>
                    <strong style={{ color: connection.supportsCawpile ? 'var(--teal)' : 'var(--coral)' }}>
                      {connection.supportsCawpile ? 'Supported' : 'Missing'}
                    </strong>
                  </div>
                  {bookOrbitSyncedAt && (
                    <div className="info-row">
                      <span>Last synced</span>
                      <span>{new Date(bookOrbitSyncedAt).toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' })}</span>
                    </div>
                  )}
                  <div style={{ padding: '8px 0', display: 'flex', flexDirection: 'column', gap: 4 }}>
                    <button type="button" className="text-btn" style={{ paddingLeft: 0, textAlign: 'left' }} onClick={() => { void onRefreshBooks(); }}>
                      Refresh Books
                    </button>
                    <button type="button" className="btn-danger-ghost" onClick={onDisconnect}>
                      Disconnect &amp; Use Demo Library
                    </button>
                  </div>
                </>
              ) : (
                <>
                  <div className="info-row">
                    <span>Books loaded</span>
                    <span className="tnum">{moduleCounts.books}</span>
                  </div>
                  <div style={{ padding: '8px 0' }}>
                    <button type="button" className="text-btn" style={{ paddingLeft: 0 }} onClick={onResetDemo}>
                      Reset Demo Books &amp; Draft
                    </button>
                  </div>
                </>
              )}
            </div>
          </section>

          <section className="section-block">
            <div className="section-header">
              <h2 className="section-title">Connect to BookOrbit</h2>
            </div>
            <form className="zine-card" style={{ padding: 14 }} onSubmit={handleConnect}>
              <div className="field">
                <label htmlFor="bo-url">BookOrbit Server URL</label>
                <input
                  id="bo-url"
                  type="text"
                  inputMode="url"
                  placeholder="https://books.example.com"
                  value={lockedUrl ?? urlInput}
                  disabled={Boolean(lockedUrl)}
                  onChange={(e) => setUrlInput(e.target.value)}
                  required
                />
              </div>

              <div className="segmented" style={{ marginBottom: 14 }}>
                <button
                  type="button"
                  className={`seg-btn ${authMode === 'apiKey' ? 'active' : ''}`}
                  onClick={() => setAuthMode('apiKey')}
                >
                  API Key
                </button>
                <button
                  type="button"
                  className={`seg-btn ${authMode === 'login' ? 'active' : ''}`}
                  onClick={() => setAuthMode('login')}
                >
                  Username &amp; Password
                </button>
              </div>

              {authMode === 'apiKey' ? (
                serverConfig.serverHasApiKey && (lockedUrl ?? urlInput) === serverConfig.defaultServerUrl ? (
                  <p style={{ fontSize: '0.86rem', color: 'var(--teal)', margin: '0 0 14px', fontWeight: 600 }}>
                    This container has a server-side BOOKORBIT_API_KEY configured. Leave the field empty to use it.
                  </p>
                ) : (
                  <div className="field">
                    <label htmlFor="bo-key">Read &amp; Write API Key</label>
                    <input
                      id="bo-key"
                      type="password"
                      placeholder="BookOrbit API Key"
                      value={apiKey}
                      onChange={(e) => setApiKey(e.target.value)}
                      required
                    />
                  </div>
                )
              ) : (
                <>
                  <div className="field">
                    <label htmlFor="bo-user">Username</label>
                    <input
                      id="bo-user"
                      type="text"
                      value={username}
                      onChange={(e) => setUsername(e.target.value)}
                      required
                    />
                  </div>
                  <div className="field">
                    <label htmlFor="bo-pass">Password</label>
                    <input
                      id="bo-pass"
                      type="password"
                      value={password}
                      onChange={(e) => setPassword(e.target.value)}
                      required
                    />
                  </div>
                </>
              )}

              {error && (
                <div className="banner error" role="alert">
                  <AlertIcon />
                  <span>{error}</span>
                </div>
              )}

              {bookOrbitNotice && (
                <div className="banner success" role="status">
                  <SealCheckIcon size={18} />
                  <span>{bookOrbitNotice}</span>
                </div>
              )}

              <button type="submit" className="btn-primary" disabled={busy}>
                {busy ? 'Connecting...' : 'Test & Connect'}
              </button>
              <p style={{ margin: '10px 0 0', fontSize: '0.8rem', color: 'var(--secondary-ink)' }}>
                Requests pass through this server's built-in BookOrbit proxy, avoiding browser CORS issues.
              </p>
            </form>
          </section>
        </>
      )}

      {mediaEnabled && (
        <section className="section-block">
          <div className="section-header">
            <h2 className="section-title">Connect to Refract (Movies &amp; Games)</h2>
          </div>
          {refractConnection ? (
            <div className="zine-card" style={{ padding: '4px 14px' }}>
              {refractNotice && (
                <div className="banner success" role="status" style={{ marginTop: 10, marginBottom: 4 }}>
                  <SealCheckIcon size={18} />
                  <span>{refractNotice}</span>
                </div>
              )}
              <div className="info-row">
                <span>Mode</span>
                <strong>Refract Live</strong>
              </div>
              <div className="info-row">
                <span>Account</span>
                <span>{refractConnection.username ? `@${refractConnection.username}` : refractConnection.displayName || 'Connected'}</span>
              </div>
              <div className="info-row">
                <span>Ratings Write</span>
                <strong style={{ color: canWriteRefract ? 'var(--teal)' : 'var(--coral)' }}>
                  {canWriteRefract ? 'Ready' : 'Missing ratings:write'}
                </strong>
              </div>
              {refractSyncedAt && (
                <div className="info-row">
                  <span>Last synced</span>
                  <span>{new Date(refractSyncedAt).toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' })}</span>
                </div>
              )}
              <div style={{ padding: '8px 0', display: 'flex', flexDirection: 'column', gap: 4 }}>
                <button type="button" className="text-btn" style={{ paddingLeft: 0, textAlign: 'left' }} onClick={() => { void onRefreshRefract(); }}>
                  Refresh Movies &amp; Games
                </button>
                <button type="button" className="btn-danger-ghost" onClick={onDisconnectRefract}>
                  Disconnect &amp; Use Local Library
                </button>
              </div>
            </div>
          ) : (
            <form className="zine-card" style={{ padding: 14 }} onSubmit={handleConnectRefract}>
              {serverConfig.serverHasRefractKey ? (
                <p style={{ fontSize: '0.86rem', color: 'var(--teal)', margin: '0 0 12px', fontWeight: 600 }}>
                  This container has a server-side REFRACT_API_KEY configured. Leave the field empty to use it.
                </p>
              ) : null}
              <div className="field">
                <label htmlFor="refract-key">Refract Personal Key (rfk_...)</label>
                <input
                  id="refract-key"
                  type="password"
                  placeholder="rfk_..."
                  value={refractKey}
                  onChange={(e) => setRefractKey(e.target.value)}
                  required={!serverConfig.serverHasRefractKey}
                />
              </div>
              {refractError && (
                <div className="banner error" role="alert">
                  <AlertIcon />
                  <span>{refractError}</span>
                </div>
              )}
              {refractNotice && (
                <div className="banner success" role="status">
                  <SealCheckIcon size={18} />
                  <span>{refractNotice}</span>
                </div>
              )}
              <button type="submit" className="btn-primary" disabled={refractBusy}>
                {refractBusy ? 'Connecting...' : 'Test & Connect Refract'}
              </button>
              <p style={{ margin: '10px 0 0', fontSize: '0.8rem', color: 'var(--secondary-ink)' }}>
                Create a personal key in Refract under Integrations -&gt; Access and connected apps with library:read, history:read, ratings:read, and ratings:write.
              </p>
            </form>
          )}
        </section>
      )}

      {(['movies', 'games'] as const)
        .filter((id) => enabledModuleIds.includes(id))
        .map((id) => {
          const mod = allModules.find((m) => m.id === id)!;
          return (
            <section key={id} className="section-block">
              <div className="section-header">
                <h2 className="section-title">{mod.displayName} Library</h2>
              </div>
              <div className="zine-card" style={{ padding: '4px 14px' }}>
                <div className="info-row">
                  <span>Mode</span>
                  <strong>{refractConnection ? 'Refract Live' : 'Local Library'}</strong>
                </div>
                <div className="info-row">
                  <span>{mod.itemNounPlural.charAt(0).toUpperCase() + mod.itemNounPlural.slice(1)} loaded</span>
                  <span className="tnum">{moduleCounts[id]}</span>
                </div>
                {!refractConnection && (
                  <div style={{ padding: '8px 0' }}>
                    <button type="button" className="text-btn" style={{ paddingLeft: 0 }} onClick={() => onResetLocalModule(id)}>
                      Reset Sample {mod.displayName}
                    </button>
                  </div>
                )}
              </div>
            </section>
          );
        })}

      <section className="section-block">
        <div className="section-header">
          <h2 className="section-title">Comfort &amp; Pacing</h2>
        </div>
        <div className="zine-card" style={{ padding: '6px 14px' }}>
          <div className="info-row">
            <span>Appearance</span>
            <div className="segmented" style={{ width: 196 }}>
              {(['auto', 'light', 'dark'] as ThemePref[]).map((theme) => (
                <button
                  key={theme}
                  type="button"
                  className={`seg-btn ${prefs.theme === theme ? 'active' : ''}`}
                  style={{ minHeight: 32, fontSize: '0.78rem', textTransform: 'capitalize' }}
                  onClick={() => onUpdatePrefs({ ...prefs, theme })}
                >
                  {theme}
                </button>
              ))}
            </div>
          </div>
          <label className="toggle-row" style={{ borderBottom: '1px solid var(--border)' }}>
            <span>Haptic ticks (mobile)</span>
            <input
              type="checkbox"
              className="toggle-switch"
              checked={prefs.hapticsEnabled}
              onChange={(e) => onUpdatePrefs({ ...prefs, hapticsEnabled: e.target.checked })}
            />
          </label>
          <label className="toggle-row">
            <span>Show "Narrow it down" helper first</span>
            <input
              type="checkbox"
              className="toggle-switch"
              checked={prefs.showVibeHelperByDefault}
              onChange={(e) => onUpdatePrefs({ ...prefs, showVibeHelperByDefault: e.target.checked })}
            />
          </label>
        </div>
      </section>

      <section className="section-block">
        <div className="section-header">
          <h2 className="section-title">About CAWPILE</h2>
        </div>
        <div className="zine-card" style={{ fontSize: '0.88rem', color: 'var(--secondary-ink)' }}>
          <p style={{ margin: '0 0 8px' }}>
            Every enabled module (Books, Movies, Video Games) uses the same 7-track CAWPILE scale scored 1 to 10.
          </p>
          <p style={{ margin: 0 }}>
            Score equals the mean rounded to 1 decimal, and stars equal the rounded score halved (0.5 to 5.0). Refract stores half stars directly as integers 1 to 10. OrbitPILE v{serverConfig.version}.
          </p>
        </div>
      </section>
    </div>
  );
};
