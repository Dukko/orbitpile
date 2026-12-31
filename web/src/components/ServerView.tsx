import React, { useState } from 'react';
import type { ConnectionSettings, ServerConfig } from '../lib/api';
import type { ThemePref, UserPrefs } from '../lib/storage';
import { AlertIcon, SealCheckIcon } from './Icons';

interface ServerViewProps {
  serverConfig: ServerConfig;
  connection: ConnectionSettings | null;
  bookCount: number;
  prefs: UserPrefs;
  banner: string | null;
  onConnectApiKey: (url: string, apiKey: string) => Promise<void>;
  onConnectLogin: (url: string, username: string, password: string) => Promise<void>;
  onConnectServerKey: (url: string) => Promise<void>;
  onDisconnect: () => void;
  onResetDemo: () => void;
  onUpdatePrefs: (next: UserPrefs) => void;
}

export const ServerView: React.FC<ServerViewProps> = ({
  serverConfig,
  connection,
  bookCount,
  prefs,
  banner,
  onConnectApiKey,
  onConnectLogin,
  onConnectServerKey,
  onDisconnect,
  onResetDemo,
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

  const handleConnect = async (e: React.FormEvent) => {
    e.preventDefault();
    setBusy(true);
    setError(null);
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

  return (
    <div>
      <div className="page-header">
        <h1 className="page-title">Server</h1>
      </div>

      {banner && (
        <div className="banner success">
          <SealCheckIcon size={18} />
          <span>{banner}</span>
        </div>
      )}

      <section className="section-block" style={{ marginTop: 0 }}>
        <div className="section-header">
          <h2 className="section-title">Current Library</h2>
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
              <div style={{ padding: '8px 0' }}>
                <button type="button" className="btn-danger-ghost" onClick={onDisconnect}>
                  Disconnect &amp; Use Demo Library
                </button>
              </div>
            </>
          ) : (
            <>
              <div className="info-row">
                <span>Books loaded</span>
                <span className="tnum">{bookCount}</span>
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
              type="url"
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

          <button type="submit" className="btn-primary" disabled={busy}>
            {busy ? 'Connecting...' : 'Test & Connect'}
          </button>
          <p style={{ margin: '10px 0 0', fontSize: '0.8rem', color: 'var(--secondary-ink)' }}>
            Requests pass through this server's built-in BookOrbit proxy, avoiding browser CORS issues.
          </p>
        </form>
      </section>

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
            Each book is scored from 1 to 10 across seven categories. Fiction uses Characters, Atmosphere, Writing, Plot, Intrigue, Logic, and Enjoyment. Non-fiction uses Credibility, Authenticity, Writing, Personal impact, Intrigue, Logic, and Enjoyment.
          </p>
          <p style={{ margin: 0 }}>
            Matches BookOrbit's exact formula: score equals the mean rounded to 1 decimal, and stars equal the rounded score halved (0.5 to 5.0). OrbitPILE v{serverConfig.version}.
          </p>
        </div>
      </section>
    </div>
  );
};
