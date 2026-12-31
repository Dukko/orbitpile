import { useCallback, useEffect, useState } from 'react';
import {
  deleteCawpileRating,
  fetchAppInfo,
  fetchReadingHistory,
  fetchServerConfig,
  loginWithPassword,
  saveCawpileRating,
  type ConnectionSettings,
  type ServerConfig,
} from './lib/api';
import { cawpileScore, cawpileStars, type CawpileSlot, type CawpileVariant, type PartialCawpileScores, type SaveCawpileRequest } from './lib/cawpile';
import { createDemoBooks, createSeedDraft, effectiveStars, type CawpileDraft, type ReadingHistoryItem } from './lib/demoBooks';
import {
  hasSeededDemo,
  loadConnection,
  loadDrafts,
  loadPrefs,
  markSeededDemo,
  saveConnection,
  saveDrafts,
  savePrefs,
  type UserPrefs,
} from './lib/storage';
import { BookDetailModal } from './components/BookDetailModal';
import { HistoryView } from './components/HistoryView';
import { BooksIcon, SealCheckIcon, SlidersIcon } from './components/Icons';
import { RatingStudio } from './components/RatingStudio';
import { ServerView } from './components/ServerView';
import { ToRateView } from './components/ToRateView';

type TabId = 'toRate' | 'history' | 'server';

export function App() {
  const [tab, setTab] = useState<TabId>('toRate');
  const [serverConfig, setServerConfig] = useState<ServerConfig>({
    defaultServerUrl: null,
    allowCustomServer: true,
    serverHasApiKey: false,
    version: '1.0.0',
  });
  const [connection, setConnection] = useState<ConnectionSettings | null>(() => loadConnection());
  const [items, setItems] = useState<ReadingHistoryItem[]>([]);
  const [drafts, setDrafts] = useState<Record<number, CawpileDraft>>(() => loadDrafts());
  const [prefs, setPrefs] = useState<UserPrefs>(() => loadPrefs());
  const [activeRatingItem, setActiveRatingItem] = useState<ReadingHistoryItem | null>(null);
  const [detailItem, setDetailItem] = useState<ReadingHistoryItem | null>(null);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [banner, setBanner] = useState<string | null>(null);

  // Sync theme override to <html>
  useEffect(() => {
    const root = document.documentElement;
    if (prefs.theme === 'auto') {
      root.removeAttribute('data-theme');
    } else {
      root.setAttribute('data-theme', prefs.theme);
    }
    savePrefs(prefs);
  }, [prefs]);

  const loadLiveBooks = useCallback(async (conn: ConnectionSettings) => {
    setErrorMessage(null);
    try {
      const page = await fetchReadingHistory(conn);
      setItems(page.items);
    } catch (err) {
      setErrorMessage(err instanceof Error ? err.message : 'Unable to load reading history.');
    }
  }, []);

  // Bootstrap server config & initial books (plus optional ?studio=1 / ?tab= query params)
  useEffect(() => {
    const params = new URLSearchParams(window.location.search);
    const paramTab = params.get('tab');
    if (paramTab === 'history' || paramTab === 'server' || paramTab === 'toRate') {
      setTab(paramTab);
    }

    const startDemo = (resetSeed: boolean) => {
      const books = createDemoBooks();
      setItems(books);
      if (resetSeed) {
        const seed = createSeedDraft();
        const nextDrafts = { ...loadDrafts(), [seed.attemptId]: seed };
        setDrafts(nextDrafts);
        saveDrafts(nextDrafts);
        markSeededDemo();
      }
      if (params.get('studio') === '1') {
        setActiveRatingItem(books[0]);
      }
    };

    (async () => {
      const cfg = await fetchServerConfig();
      setServerConfig(cfg);

      const savedConn = loadConnection();
      if (savedConn) {
        setConnection(savedConn);
        await loadLiveBooks(savedConn);
        return;
      }

      if (cfg.defaultServerUrl && cfg.serverHasApiKey) {
        const autoConn: ConnectionSettings = {
          serverUrl: cfg.defaultServerUrl,
          authKind: 'serverKey',
          token: '',
          supportsCawpile: true,
        };
        try {
          const info = await fetchAppInfo(autoConn);
          const ready: ConnectionSettings = {
            ...autoConn,
            serverVersion: info.version,
            supportsCawpile: Boolean(info.features?.includes('cawpile-ratings')),
          };
          setConnection(ready);
          saveConnection(ready);
          await loadLiveBooks(ready);
          return;
        } catch {
          // fall back to demo mode if upstream is temporarily unreachable
        }
      }

      startDemo(!hasSeededDemo());
    })();
  }, [loadLiveBooks]);

  const handleSaveDraft = (
    item: ReadingHistoryItem,
    variant: CawpileVariant,
    scores: PartialCawpileScores,
    currentSlot: CawpileSlot
  ) => {
    const hasAny = Object.keys(scores).length > 0;
    setDrafts((prev) => {
      const next = { ...prev };
      if (!hasAny) {
        delete next[item.id];
      } else {
        next[item.id] = {
          attemptId: item.id,
          bookId: item.bookId,
          bookTitle: item.title || 'Untitled Book',
          variant,
          scores,
          currentSlot,
          updatedAt: new Date().toISOString(),
        };
      }
      saveDrafts(next);
      return next;
    });
  };

  const clearDraft = (attemptId: number) => {
    setDrafts((prev) => {
      if (!prev[attemptId]) return prev;
      const next = { ...prev };
      delete next[attemptId];
      saveDrafts(next);
      return next;
    });
  };

  const handleCommitRating = async (item: ReadingHistoryItem, request: SaveCawpileRequest) => {
    const fallbackScore = cawpileScore(request.scores);
    const fallbackStars = cawpileStars(fallbackScore);

    if (connection) {
      const res = await saveCawpileRating(connection, item.id, item.bookId, request);
      setItems((prev) =>
        prev.map((row) =>
          row.id === item.id
            ? {
                ...row,
                cawpile: res.cawpile ?? { variant: request.variant, scores: request.scores, score: fallbackScore },
                rating: res.rating ?? Math.round(fallbackStars),
                ratingExact: res.ratingExact ?? (Number.isInteger(fallbackStars) ? null : fallbackStars),
              }
            : row
        )
      );
    } else {
      setItems((prev) =>
        prev.map((row) =>
          row.id === item.id
            ? {
                ...row,
                cawpile: { variant: request.variant, scores: request.scores, score: fallbackScore },
                rating: Math.round(fallbackStars),
                ratingExact: Number.isInteger(fallbackStars) ? null : fallbackStars,
              }
            : row
        )
      );
    }
    clearDraft(item.id);
  };

  const handleRemoveCawpile = async (item: ReadingHistoryItem) => {
    if (connection) {
      await deleteCawpileRating(connection, item.id);
    }
    setItems((prev) => prev.map((row) => (row.id === item.id ? { ...row, cawpile: null } : row)));
    clearDraft(item.id);
  };

  const establishConnection = async (base: Omit<ConnectionSettings, 'supportsCawpile' | 'serverVersion'>, okMessage: string) => {
    const info = await fetchAppInfo(base);
    await fetchReadingHistory(base, 1);
    const ready: ConnectionSettings = {
      ...base,
      serverVersion: info.version,
      supportsCawpile: Boolean(info.features?.includes('cawpile-ratings')),
    };
    setConnection(ready);
    saveConnection(ready);
    setBanner(
      ready.supportsCawpile
        ? okMessage
        : "Connected, though this server doesn't report cawpile-ratings yet."
    );
    await loadLiveBooks(ready);
  };

  const nextBookAfterCurrent =
    items.find(
      (row) => row.id !== activeRatingItem?.id && (Boolean(drafts[row.id]) || (!row.cawpile && effectiveStars(row) === null))
    ) ?? null;

  return (
    <div className="app-shell">
      <header className="top-bar">
        <div className="top-bar-inner">
          <div className="brand">
            <img src="/icon-512.png" alt="" />
            <span>OrbitPILE</span>
          </div>
          <nav className="top-tabs" aria-label="Primary navigation">
            <button type="button" className={`top-tab ${tab === 'toRate' ? 'active' : ''}`} onClick={() => setTab('toRate')}>
              <BooksIcon size={17} /> To Rate
            </button>
            <button type="button" className={`top-tab ${tab === 'history' ? 'active' : ''}`} onClick={() => setTab('history')}>
              <SealCheckIcon size={17} /> History
            </button>
            <button type="button" className={`top-tab ${tab === 'server' ? 'active' : ''}`} onClick={() => setTab('server')}>
              <SlidersIcon size={17} /> Server
            </button>
          </nav>
          <button type="button" className="status-pill" onClick={() => setTab('server')}>
            <span className={`status-dot ${connection ? 'live' : ''}`} />
            {connection ? 'Live' : 'Demo'}
          </button>
        </div>
      </header>

      <main className="main-container">
        {tab === 'toRate' && (
          <ToRateView
            connection={connection}
            isDemo={!connection}
            items={items}
            drafts={drafts}
            errorMessage={errorMessage}
            onStartRating={setActiveRatingItem}
            onOpenServer={() => setTab('server')}
            onOpenHistory={() => setTab('history')}
          />
        )}

        {tab === 'history' && (
          <HistoryView connection={connection} items={items} onSelectBook={setDetailItem} />
        )}

        {tab === 'server' && (
          <ServerView
            serverConfig={serverConfig}
            connection={connection}
            bookCount={items.length}
            prefs={prefs}
            banner={banner}
            onConnectApiKey={(url, key) =>
              establishConnection({ serverUrl: url, authKind: 'apiKey', token: key.trim() }, 'Connected to BookOrbit.')
            }
            onConnectServerKey={(url) =>
              establishConnection({ serverUrl: url, authKind: 'serverKey', token: '' }, 'Connected using server API key.')
            }
            onConnectLogin={async (url, user, pass) => {
              const res = await loginWithPassword(url, user, pass);
              await establishConnection(
                { serverUrl: url, authKind: 'bearer', token: res.accessToken, username: user },
                'Signed in to BookOrbit.'
              );
            }}
            onDisconnect={() => {
              setConnection(null);
              saveConnection(null);
              setErrorMessage(null);
              setBanner('Switched back to Demo Library.');
              setItems(createDemoBooks());
            }}
            onResetDemo={() => {
              const books = createDemoBooks();
              const seed = createSeedDraft();
              const nextDrafts = { ...drafts, [seed.attemptId]: seed };
              setItems(books);
              setDrafts(nextDrafts);
              saveDrafts(nextDrafts);
              setBanner('Demo Library reset with fresh sample books.');
            }}
            onUpdatePrefs={setPrefs}
          />
        )}
      </main>

      <nav className="bottom-nav" aria-label="Primary navigation">
        <button type="button" className={`nav-item ${tab === 'toRate' ? 'active' : ''}`} onClick={() => setTab('toRate')}>
          <BooksIcon size={22} />
          <span>To Rate</span>
        </button>
        <button type="button" className={`nav-item ${tab === 'history' ? 'active' : ''}`} onClick={() => setTab('history')}>
          <SealCheckIcon size={22} />
          <span>History</span>
        </button>
        <button type="button" className={`nav-item ${tab === 'server' ? 'active' : ''}`} onClick={() => setTab('server')}>
          <SlidersIcon size={22} />
          <span>Server</span>
        </button>
      </nav>

      {detailItem && (
        <BookDetailModal
          item={items.find((i) => i.id === detailItem.id) ?? detailItem}
          connection={connection}
          onClose={() => setDetailItem(null)}
          onRerate={(book) => setActiveRatingItem(book)}
          onRemoveCawpile={handleRemoveCawpile}
        />
      )}

      {activeRatingItem && (
        <RatingStudio
          key={activeRatingItem.id}
          item={activeRatingItem}
          connection={connection}
          isDemo={!connection}
          initialDraft={drafts[activeRatingItem.id]}
          hapticsEnabled={prefs.hapticsEnabled}
          showVibeHelperByDefault={prefs.showVibeHelperByDefault}
          nextBookAfterCurrent={nextBookAfterCurrent}
          onSaveDraft={handleSaveDraft}
          onCommitRating={handleCommitRating}
          onClose={() => setActiveRatingItem(null)}
          onRateNext={(next) => setActiveRatingItem(next)}
        />
      )}
    </div>
  );
}
