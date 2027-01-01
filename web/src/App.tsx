import { useCallback, useEffect, useMemo, useState } from 'react';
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
import { cawpileScore, cawpileStars, type CawpileSlot, type CawpileVariant, type PartialCawpileScores } from './lib/cawpile';
import { createDemoBooks, createSeedDraft, type CawpileDraft, type ReadingHistoryItem } from './lib/demoBooks';
import {
  breakdownKey,
  draftKey,
  getModule,
  mediaItemFromBook,
  MODULES,
  moduleDraftFromBookDraft,
  refractValueForStars,
  starsFromRefractValue,
  type MediaItem,
  type ModuleDraft,
  type ModuleRating,
  type RatingModuleId,
} from './lib/modules';
import {
  checkRefractChangesHead,
  deleteRefractRating,
  fetchRefractGames,
  fetchRefractMe,
  fetchRefractMovies,
  saveRefractRating,
  type RefractConnectionSettings,
} from './lib/refractApi';
import {
  clearBookOrbitCache,
  clearRefractCache,
  hasSeededDemo,
  isCacheFresh,
  loadActiveModule,
  loadConnection,
  loadDrafts,
  loadEnabledModules,
  loadLiveCache,
  loadLocalModuleItems,
  loadModuleDrafts,
  loadPrefs,
  loadRefractBreakdowns,
  loadRefractConnection,
  loadSeededModules,
  markSeededDemo,
  saveActiveModule,
  saveConnection,
  saveDrafts,
  saveEnabledModules,
  saveLiveCache,
  saveLocalModuleItems,
  saveModuleDrafts,
  savePrefs,
  saveRefractBreakdowns,
  saveRefractConnection,
  saveSeededModules,
  type UserPrefs,
} from './lib/storage';
import { AddItemModal } from './components/AddItemModal';
import { BookDetailModal } from './components/BookDetailModal';
import { HistoryView } from './components/HistoryView';
import { SealCheckIcon, SlidersIcon } from './components/Icons';
import { ModuleIcon } from './components/ModuleSwitcher';
import { RatingStudio } from './components/RatingStudio';
import { ServerView } from './components/ServerView';
import { ToRateView } from './components/ToRateView';

type TabId = 'toRate' | 'history' | 'server';

const PALETTES = [
  { spine: '#E0523E', base: '#1F4E8C', accent: '#F4C26B', ink: '#F6F1E7' },
  { spine: '#1F4E8C', base: '#C94C38', accent: '#F7E6C4', ink: '#FFFDF8' },
  { spine: '#D9961A', base: '#28665A', accent: '#E9D9A9', ink: '#F7F5EE' },
  { spine: '#E0523E', base: '#2E3557', accent: '#F2A68D', ink: '#F7F3EB' },
];

export function App() {
  const [tab, setTab] = useState<TabId>('toRate');
  const [serverConfig, setServerConfig] = useState<ServerConfig>({
    defaultServerUrl: null,
    allowCustomServer: true,
    serverHasApiKey: false,
    serverHasRefractKey: false,
    version: '1.0.0',
  });

  const [enabledModuleIds, setEnabledModuleIds] = useState<RatingModuleId[]>(() => loadEnabledModules());
  const [activeModuleId, setActiveModuleId] = useState<RatingModuleId>(() => loadActiveModule(loadEnabledModules()));

  const [connection, setConnection] = useState<ConnectionSettings | null>(() => loadConnection());
  const [books, setBooks] = useState<ReadingHistoryItem[]>(() => {
    const conn = loadConnection();
    const cache = loadLiveCache();
    if (conn && cache.bookOrbitServerUrl === conn.serverUrl && cache.bookOrbitItems) {
      return cache.bookOrbitItems;
    }
    return [];
  });
  const [bookOrbitSyncedAt, setBookOrbitSyncedAt] = useState<string | null>(() => {
    const conn = loadConnection();
    const cache = loadLiveCache();
    return conn && cache.bookOrbitServerUrl === conn.serverUrl ? cache.bookOrbitSyncedAt ?? null : null;
  });
  const [bookDrafts, setBookDrafts] = useState<Record<number, CawpileDraft>>(() => loadDrafts());

  const [refractConnection, setRefractConnection] = useState<RefractConnectionSettings | null>(() => loadRefractConnection());
  const [refractBreakdowns, setRefractBreakdowns] = useState<Record<string, ModuleRating>>(() => loadRefractBreakdowns());
  const [refractModuleItems, setRefractModuleItems] = useState<{ movies: MediaItem[]; games: MediaItem[] } | null>(() => {
    if (!loadRefractConnection()) return null;
    const cache = loadLiveCache();
    if (cache.refractSyncedAt) {
      return { movies: cache.refractMovies ?? [], games: cache.refractGames ?? [] };
    }
    return { movies: [], games: [] };
  });
  const [refractSyncedAt, setRefractSyncedAt] = useState<string | null>(() => {
    if (!loadRefractConnection()) return null;
    return loadLiveCache().refractSyncedAt ?? null;
  });
  const [localModuleItems, setLocalModuleItems] = useState<Partial<Record<RatingModuleId, MediaItem[]>>>(() => loadLocalModuleItems());
  const [moduleDrafts, setModuleDrafts] = useState<Record<string, ModuleDraft>>(() => loadModuleDrafts());

  const [prefs, setPrefs] = useState<UserPrefs>(() => loadPrefs());
  const [activeRatingItem, setActiveRatingItem] = useState<MediaItem | null>(null);
  const [detailItem, setDetailItem] = useState<MediaItem | null>(null);
  const [showAddModal, setShowAddModal] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [refractError, setRefractError] = useState<string | null>(null);
  const [banner, setBanner] = useState<string | null>(null);
  const [bookOrbitNotice, setBookOrbitNotice] = useState<string | null>(null);
  const [refractNotice, setRefractNotice] = useState<string | null>(null);

  useEffect(() => {
    const root = document.documentElement;
    if (prefs.theme === 'auto') root.removeAttribute('data-theme');
    else root.setAttribute('data-theme', prefs.theme);
    savePrefs(prefs);
  }, [prefs]);

  const ensureLocalModuleSeeded = useCallback((id: 'movies' | 'games') => {
    const mod = getModule(id);
    setLocalModuleItems((prev) => {
      if (prev[id]) return prev;
      const next = { ...prev, [id]: mod.sampleItems() };
      saveLocalModuleItems(next);
      return next;
    });
    const seeded = loadSeededModules();
    if (!seeded.includes(id)) {
      const seed = mod.initialSeedDraft();
      if (seed) {
        setModuleDrafts((prev) => {
          const next = { ...prev, [seed.key]: seed };
          saveModuleDrafts(next);
          return next;
        });
      }
      saveSeededModules([...seeded, id]);
    }
  }, []);

  const loadLiveBooks = useCallback(async (conn: ConnectionSettings): Promise<number> => {
    setErrorMessage(null);
    try {
      const page = await fetchReadingHistory(conn);
      const syncedAt = new Date().toISOString();
      setBooks(page.items);
      setBookOrbitSyncedAt(syncedAt);
      saveLiveCache({
        bookOrbitServerUrl: conn.serverUrl,
        bookOrbitItems: page.items,
        bookOrbitSyncedAt: syncedAt,
      });
      return page.items.length;
    } catch (err) {
      setErrorMessage(err instanceof Error ? err.message : 'Unable to load reading history.');
      return 0;
    }
  }, []);

  const loadRefractLibraries = useCallback(
    async (
      conn: RefractConnectionSettings,
      breakdowns: Record<string, ModuleRating>,
      options?: { checkETag?: boolean }
    ): Promise<{ movies: number; games: number }> => {
      setRefractError(null);
      try {
        const cache = loadLiveCache();
        const hasCached = Boolean(cache.refractSyncedAt);
        if (options?.checkETag !== false && hasCached && cache.refractETag) {
          try {
            const head = await checkRefractChangesHead(conn, cache.refractETag);
            if (!head.changed) {
              const syncedAt = new Date().toISOString();
              setRefractSyncedAt(syncedAt);
              saveLiveCache({
                refractSyncedAt: syncedAt,
                refractETag: head.etag ?? cache.refractETag,
              });
              return {
                movies: (cache.refractMovies ?? []).length,
                games: (cache.refractGames ?? []).length,
              };
            }
          } catch {
            // fall through to full fetch
          }
        }

        const [movies, games, head] = await Promise.all([
          fetchRefractMovies(conn, breakdowns),
          fetchRefractGames(conn, breakdowns),
          checkRefractChangesHead(conn, null).catch(() => ({ changed: true, etag: null })),
        ]);
        const syncedAt = new Date().toISOString();
        setRefractModuleItems({ movies, games });
        setRefractSyncedAt(syncedAt);
        saveLiveCache({
          refractUsername: conn.username ?? null,
          refractMovies: movies,
          refractGames: games,
          refractSyncedAt: syncedAt,
          refractETag: head.etag,
        });
        return { movies: movies.length, games: games.length };
      } catch (err) {
        setRefractError(err instanceof Error ? err.message : 'Unable to load Refract library.');
        return { movies: 0, games: 0 };
      }
    },
    []
  );

  // Bootstrap config, modules, BookOrbit, and Refract
  useEffect(() => {
    const params = new URLSearchParams(window.location.search);
    const paramTab = params.get('tab');
    if (paramTab === 'history' || paramTab === 'server' || paramTab === 'toRate') {
      setTab(paramTab);
    }
    const hasSavedRefract = Boolean(loadRefractConnection());
    if (params.get('modules') === 'all') {
      const allIds: RatingModuleId[] = ['books', 'movies', 'games'];
      setEnabledModuleIds(allIds);
      saveEnabledModules(allIds);
      if (!hasSavedRefract) {
        ensureLocalModuleSeeded('movies');
        ensureLocalModuleSeeded('games');
      }
    } else if (!hasSavedRefract) {
      const initialEnabled = loadEnabledModules();
      if (initialEnabled.includes('movies')) ensureLocalModuleSeeded('movies');
      if (initialEnabled.includes('games')) ensureLocalModuleSeeded('games');
    }
    const paramMod = params.get('module');
    if (paramMod === 'books' || paramMod === 'movies' || paramMod === 'games') {
      const targetMod: RatingModuleId = paramMod;
      setEnabledModuleIds((prev) => {
        if (prev.includes(targetMod)) return prev;
        const next: RatingModuleId[] = [...prev, targetMod];
        saveEnabledModules(next);
        return next;
      });
      if (targetMod !== 'books' && !hasSavedRefract) ensureLocalModuleSeeded(targetMod);
      setActiveModuleId(targetMod);
      saveActiveModule(targetMod);
    }

    const startDemo = (resetSeed: boolean) => {
      const demo = createDemoBooks();
      setBooks(demo);
      if (resetSeed) {
        const seed = createSeedDraft();
        const nextDrafts = { ...loadDrafts(), [seed.attemptId]: seed };
        setBookDrafts(nextDrafts);
        saveDrafts(nextDrafts);
        markSeededDemo();
      }
      if (params.get('studio') === '1' && (!paramMod || paramMod === 'books')) {
        setActiveRatingItem(mediaItemFromBook(demo[0]));
      }
    };

    (async () => {
      const cfg = await fetchServerConfig();
      setServerConfig(cfg);

      const cache = loadLiveCache();
      const savedRefract = loadRefractConnection();
      if (savedRefract) {
        setRefractConnection(savedRefract);
        if (cache.refractSyncedAt) {
          setRefractModuleItems({ movies: cache.refractMovies ?? [], games: cache.refractGames ?? [] });
          setRefractSyncedAt(cache.refractSyncedAt);
        }
        if (!isCacheFresh(cache.refractSyncedAt)) {
          await loadRefractLibraries(savedRefract, loadRefractBreakdowns());
        }
      } else if (cfg.serverHasRefractKey && (loadEnabledModules().includes('movies') || loadEnabledModules().includes('games'))) {
        try {
          const me = await fetchRefractMe({ authKind: 'serverKey', token: '' });
          const autoRefract: RefractConnectionSettings = {
            authKind: 'serverKey',
            token: '',
            username: me.username,
            displayName: me.display_name,
            scopes: me.credential?.scopes ?? [],
          };
          setRefractConnection(autoRefract);
          saveRefractConnection(autoRefract);
          await loadRefractLibraries(autoRefract, loadRefractBreakdowns());
        } catch {
          // keep local library
        }
      }

      const savedConn = loadConnection();
      if (savedConn) {
        setConnection(savedConn);
        const hasValidBookCache =
          cache.bookOrbitServerUrl === savedConn.serverUrl &&
          Boolean(cache.bookOrbitSyncedAt) &&
          Array.isArray(cache.bookOrbitItems);
        if (hasValidBookCache) {
          setBooks(cache.bookOrbitItems!);
          setBookOrbitSyncedAt(cache.bookOrbitSyncedAt!);
        }
        if (!hasValidBookCache || !isCacheFresh(cache.bookOrbitSyncedAt)) {
          await loadLiveBooks(savedConn);
        }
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
          // fall back to demo
        }
      }

      startDemo(!hasSeededDemo());
    })();
  }, [ensureLocalModuleSeeded, loadLiveBooks, loadRefractLibraries]);

  const allItemsByModule: Record<RatingModuleId, MediaItem[]> = useMemo(
    () => ({
      books: books.map(mediaItemFromBook),
      movies: refractConnection && refractModuleItems ? refractModuleItems.movies : localModuleItems.movies ?? [],
      games: refractConnection && refractModuleItems ? refractModuleItems.games : localModuleItems.games ?? [],
    }),
    [books, localModuleItems, refractConnection, refractModuleItems]
  );

  const mergedDrafts: Record<string, ModuleDraft> = useMemo(() => {
    const out: Record<string, ModuleDraft> = { ...moduleDrafts };
    for (const d of Object.values(bookDrafts)) {
      const converted = moduleDraftFromBookDraft(d);
      out[converted.key] = converted;
    }
    return out;
  }, [bookDrafts, moduleDrafts]);

  const queueCounts: Record<RatingModuleId, number> = useMemo(() => {
    const countFor = (id: RatingModuleId) =>
      allItemsByModule[id].filter(
        (item) => Boolean(mergedDrafts[draftKey(id, item.id)]) || (!item.rating && item.existingStars === null)
      ).length;
    return {
      books: countFor('books'),
      movies: countFor('movies'),
      games: countFor('games'),
    };
  }, [allItemsByModule, mergedDrafts]);

  const moduleCounts: Record<RatingModuleId, number> = {
    books: allItemsByModule.books.length,
    movies: allItemsByModule.movies.length,
    games: allItemsByModule.games.length,
  };

  const enabledModules = MODULES.filter((m) => enabledModuleIds.includes(m.id));
  const activeModule = getModule(activeModuleId);
  const activeItems = allItemsByModule[activeModuleId];
  const activeIsRefract = Boolean(refractConnection && (activeModuleId === 'movies' || activeModuleId === 'games'));

  const handleToggleModule = (id: RatingModuleId, enabled: boolean) => {
    setEnabledModuleIds((prev) => {
      let next: RatingModuleId[];
      if (enabled) {
        if (prev.includes(id)) return prev;
        next = MODULES.map((m) => m.id).filter((mId) => mId === id || prev.includes(mId));
        if (id !== 'books' && !refractConnection) ensureLocalModuleSeeded(id);
      } else {
        if (prev.length <= 1) return prev;
        next = prev.filter((x) => x !== id);
        if (activeModuleId === id) {
          const fallback = next[0];
          setActiveModuleId(fallback);
          saveActiveModule(fallback);
        }
      }
      saveEnabledModules(next);
      return next;
    });
  };

  const handleSelectModule = (id: RatingModuleId) => {
    if (!enabledModuleIds.includes(id)) return;
    setActiveModuleId(id);
    saveActiveModule(id);
    if (id !== 'books' && !refractConnection) ensureLocalModuleSeeded(id);
  };

  const handleSaveDraft = (
    item: MediaItem,
    variantId: string,
    scores: PartialCawpileScores,
    currentSlot: CawpileSlot
  ) => {
    const hasAny = Object.keys(scores).length > 0;
    if (item.moduleId === 'books' && item.bookOrbitItem) {
      const attemptId = item.bookOrbitItem.id;
      const variant: CawpileVariant = variantId === 'nonfiction' ? 'nonfiction' : 'fiction';
      setBookDrafts((prev) => {
        const next = { ...prev };
        if (!hasAny) delete next[attemptId];
        else {
          next[attemptId] = {
            attemptId,
            bookId: item.bookOrbitItem!.bookId,
            bookTitle: item.title,
            variant,
            scores,
            currentSlot,
            updatedAt: new Date().toISOString(),
          };
        }
        saveDrafts(next);
        return next;
      });
      return;
    }

    const key = draftKey(item.moduleId, item.id);
    setModuleDrafts((prev) => {
      const next = { ...prev };
      if (!hasAny) delete next[key];
      else {
        next[key] = {
          key,
          moduleId: item.moduleId,
          itemId: item.id,
          itemTitle: item.title,
          variantId,
          scores,
          currentSlot,
          updatedAt: new Date().toISOString(),
        };
      }
      saveModuleDrafts(next);
      return next;
    });
  };

  const clearDraftForItem = (item: MediaItem) => {
    if (item.moduleId === 'books' && item.bookOrbitItem) {
      const attemptId = item.bookOrbitItem.id;
      setBookDrafts((prev) => {
        if (!prev[attemptId]) return prev;
        const next = { ...prev };
        delete next[attemptId];
        saveDrafts(next);
        return next;
      });
      return;
    }
    const key = draftKey(item.moduleId, item.id);
    setModuleDrafts((prev) => {
      if (!prev[key]) return prev;
      const next = { ...prev };
      delete next[key];
      saveModuleDrafts(next);
      return next;
    });
  };

  const handleCommitRating = async (item: MediaItem, variantId: string, scores: Record<CawpileSlot, number>) => {
    const score = cawpileScore(scores);
    const stars = cawpileStars(score);

    if (item.moduleId === 'books' && item.bookOrbitItem) {
      const bookItem = item.bookOrbitItem;
      const variant: CawpileVariant = variantId === 'nonfiction' ? 'nonfiction' : 'fiction';
      if (connection) {
        const res = await saveCawpileRating(connection, bookItem.id, bookItem.bookId, { variant, scores });
        setBooks((prev) => {
          const next = prev.map((row) =>
            row.id === bookItem.id
              ? {
                  ...row,
                  cawpile: res.cawpile ?? { variant, scores, score },
                  rating: res.rating ?? Math.round(stars),
                  ratingExact: res.ratingExact ?? (Number.isInteger(stars) ? null : stars),
                }
              : row
          );
          saveLiveCache({
            bookOrbitServerUrl: connection.serverUrl,
            bookOrbitItems: next,
            bookOrbitSyncedAt: bookOrbitSyncedAt ?? new Date().toISOString(),
          });
          return next;
        });
      } else {
        setBooks((prev) =>
          prev.map((row) =>
            row.id === bookItem.id
              ? {
                  ...row,
                  cawpile: { variant, scores, score },
                  rating: Math.round(stars),
                  ratingExact: Number.isInteger(stars) ? null : stars,
                }
              : row
          )
        );
      }
      clearDraftForItem(item);
      return;
    }

    const modRating: ModuleRating = {
      moduleId: item.moduleId,
      variantId,
      scores,
      score,
      stars,
      ratedAt: new Date().toISOString(),
    };

    if (item.refractId && refractConnection && (item.moduleId === 'movies' || item.moduleId === 'games')) {
      const value = refractValueForStars(stars);
      await saveRefractRating(refractConnection, item.moduleId, item.refractId, value);
      const nextBreakdowns = {
        ...refractBreakdowns,
        [breakdownKey(item.moduleId, item.refractId)]: modRating,
      };
      setRefractBreakdowns(nextBreakdowns);
      saveRefractBreakdowns(nextBreakdowns);
      setRefractModuleItems((prev) => {
        const base = prev ?? { movies: [], games: [] };
        const key: 'movies' | 'games' = item.moduleId === 'movies' ? 'movies' : 'games';
        const next = {
          ...base,
          [key]: base[key].map((row) =>
            row.id === item.id ? { ...row, rating: modRating, existingStars: starsFromRefractValue(value) } : row
          ),
        };
        saveLiveCache({
          refractUsername: refractConnection.username ?? null,
          refractMovies: next.movies,
          refractGames: next.games,
          refractSyncedAt: refractSyncedAt ?? new Date().toISOString(),
        });
        return next;
      });
      clearDraftForItem(item);
      return;
    }

    setLocalModuleItems((prev) => {
      const next = {
        ...prev,
        [item.moduleId]: (prev[item.moduleId] ?? []).map((row) =>
          row.id === item.id ? { ...row, rating: modRating, existingStars: stars } : row
        ),
      };
      saveLocalModuleItems(next);
      return next;
    });
    clearDraftForItem(item);
  };

  const handleRemoveRating = async (item: MediaItem) => {
    if (item.moduleId === 'books' && item.bookOrbitItem) {
      const bookItem = item.bookOrbitItem;
      if (connection) await deleteCawpileRating(connection, bookItem.id);
      setBooks((prev) => {
        const next = prev.map((row) => (row.id === bookItem.id ? { ...row, cawpile: null } : row));
        if (connection) {
          saveLiveCache({
            bookOrbitServerUrl: connection.serverUrl,
            bookOrbitItems: next,
            bookOrbitSyncedAt: bookOrbitSyncedAt ?? new Date().toISOString(),
          });
        }
        return next;
      });
      clearDraftForItem(item);
      return;
    }

    if (item.refractId && refractConnection && (item.moduleId === 'movies' || item.moduleId === 'games')) {
      await deleteRefractRating(refractConnection, item.moduleId, item.refractId);
      const key = breakdownKey(item.moduleId, item.refractId);
      const nextBreakdowns = { ...refractBreakdowns };
      delete nextBreakdowns[key];
      setRefractBreakdowns(nextBreakdowns);
      saveRefractBreakdowns(nextBreakdowns);
      setRefractModuleItems((prev) => {
        const base = prev ?? { movies: [], games: [] };
        const modKey: 'movies' | 'games' = item.moduleId === 'movies' ? 'movies' : 'games';
        const next = {
          ...base,
          [modKey]: base[modKey].map((row) =>
            row.id === item.id ? { ...row, rating: null, existingStars: null } : row
          ),
        };
        saveLiveCache({
          refractUsername: refractConnection.username ?? null,
          refractMovies: next.movies,
          refractGames: next.games,
          refractSyncedAt: refractSyncedAt ?? new Date().toISOString(),
        });
        return next;
      });
      clearDraftForItem(item);
      return;
    }

    setLocalModuleItems((prev) => {
      const next = {
        ...prev,
        [item.moduleId]: (prev[item.moduleId] ?? []).map((row) =>
          row.id === item.id ? { ...row, rating: null, existingStars: null } : row
        ),
      };
      saveLocalModuleItems(next);
      return next;
    });
    clearDraftForItem(item);
  };

  const handleAddLocalItem = (title: string, creator: string, detail: string, rateNow: boolean) => {
    if (activeModuleId === 'books') return;
    const mod = getModule(activeModuleId);
    const pal = PALETTES[title.length % PALETTES.length];
    const chips = detail
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean)
      .slice(0, 3);
    const newItem: MediaItem = {
      id: `${activeModuleId}-${Date.now().toString(36)}`,
      moduleId: activeModuleId,
      title,
      subtitle: creator || 'Added manually',
      metadataChips: chips,
      completedOn: new Date().toISOString().slice(0, 10),
      mediaKind: activeModuleId === 'movies' ? 'movie' : 'game',
      existingStars: null,
      rating: null,
      demoCoverStyle: {
        spineHex: pal.spine,
        baseHex: pal.base,
        accentHex: pal.accent,
        inkHex: pal.ink,
        badgeText: mod.shortName,
      },
    };
    setLocalModuleItems((prev) => {
      const next = { ...prev, [activeModuleId]: [newItem, ...(prev[activeModuleId] ?? [])] };
      saveLocalModuleItems(next);
      return next;
    });
    setShowAddModal(false);
    if (rateNow) setActiveRatingItem(newItem);
  };

  const establishConnection = async (base: Omit<ConnectionSettings, 'supportsCawpile' | 'serverVersion'>, okMessage: string) => {
    setBookOrbitNotice(null);
    const info = await fetchAppInfo(base);
    await fetchReadingHistory(base, 1);
    const ready: ConnectionSettings = {
      ...base,
      serverVersion: info.version,
      supportsCawpile: Boolean(info.features?.includes('cawpile-ratings')),
    };
    setConnection(ready);
    saveConnection(ready);
    const loadedCount = await loadLiveBooks(ready);
    const noun = loadedCount === 1 ? 'book' : 'books';
    const cleanOk = okMessage.replace(/\.+$/, '');
    setBookOrbitNotice(
      ready.supportsCawpile
        ? `${cleanOk} (${loadedCount} ${noun} loaded).`
        : `Connected (${loadedCount} ${noun} loaded), though this server doesn't report cawpile-ratings yet.`
    );
  };

  const handleConnectRefract = async (apiKey: string, useServerKey: boolean) => {
    setRefractNotice(null);
    const auth: Pick<RefractConnectionSettings, 'authKind' | 'token'> = useServerKey
      ? { authKind: 'serverKey', token: '' }
      : { authKind: 'apiKey', token: apiKey.trim() };
    const me = await fetchRefractMe(auth);
    const conn: RefractConnectionSettings = {
      ...auth,
      username: me.username,
      displayName: me.display_name,
      scopes: me.credential?.scopes ?? [],
    };
    setRefractConnection(conn);
    saveRefractConnection(conn);
    const label = me.username ? `@${me.username}` : me.display_name || 'Refract';
    const counts = await loadRefractLibraries(conn, refractBreakdowns, { checkETag: false });
    setRefractNotice(
      conn.scopes.includes('ratings:write')
        ? `Connected to Refract as ${label} (${counts.movies} movies, ${counts.games} games).`
        : `Connected to Refract as ${label}, though this key is missing ratings:write.`
    );
  };

  const nextItemAfterCurrent = activeRatingItem
    ? allItemsByModule[activeRatingItem.moduleId].find(
        (row) =>
          row.id !== activeRatingItem.id &&
          (Boolean(mergedDrafts[draftKey(activeRatingItem.moduleId, row.id)]) || (!row.rating && row.existingStars === null))
      ) ?? null
    : null;

  const statusLabel =
    activeModuleId === 'books'
      ? connection
        ? 'BookOrbit Live'
        : 'Demo Library'
      : activeIsRefract
        ? 'Refract Live'
        : 'Local';
  const statusIsLive = activeModuleId === 'books' ? Boolean(connection) : activeIsRefract;

  const studioModule = activeRatingItem ? getModule(activeRatingItem.moduleId) : activeModule;
  const studioSaveLabel =
    studioModule.id === 'books'
      ? connection
        ? 'Save to BookOrbit'
        : 'Save to Demo Library'
      : activeRatingItem?.refractId && refractConnection
        ? 'Save to Refract'
        : `Save to ${studioModule.displayName} Library`;
  const studioDestLabel =
    studioModule.id === 'books'
      ? 'BookOrbit'
      : activeRatingItem?.refractId && refractConnection
        ? 'Refract'
        : 'Local';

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
              <ModuleIcon id={activeModuleId} size={17} /> To Rate
            </button>
            <button type="button" className={`top-tab ${tab === 'history' ? 'active' : ''}`} onClick={() => setTab('history')}>
              <SealCheckIcon size={17} /> History
            </button>
            <button type="button" className={`top-tab ${tab === 'server' ? 'active' : ''}`} onClick={() => setTab('server')}>
              <SlidersIcon size={17} /> Settings
            </button>
          </nav>
          <button type="button" className="status-pill" onClick={() => setTab('server')}>
            <span className={`status-dot ${statusIsLive ? 'live' : ''}`} />
            {statusLabel}
          </button>
        </div>
      </header>

      <main className="main-container">
        {tab === 'toRate' && (
          <ToRateView
            enabledModules={enabledModules}
            activeModule={activeModule}
            queueCounts={queueCounts}
            connection={connection}
            statusLabel={statusLabel}
            isLive={statusIsLive}
            items={activeItems}
            drafts={mergedDrafts}
            errorMessage={activeModuleId === 'books' ? errorMessage : activeIsRefract ? refractError : null}
            canManualAdd={activeModule.supportsManualAdd && !activeIsRefract}
            onSelectModule={handleSelectModule}
            onOpenAdd={() => setShowAddModal(true)}
            onStartRating={setActiveRatingItem}
            onOpenServer={() => setTab('server')}
            onOpenHistory={() => setTab('history')}
          />
        )}

        {tab === 'history' && (
          <HistoryView
            enabledModules={enabledModules}
            activeModule={activeModule}
            queueCounts={queueCounts}
            connection={connection}
            items={activeItems}
            onSelectModule={handleSelectModule}
            onSelectItem={setDetailItem}
          />
        )}

        {tab === 'server' && (
          <ServerView
            allModules={MODULES}
            enabledModuleIds={enabledModuleIds}
            moduleCounts={moduleCounts}
            serverConfig={serverConfig}
            connection={connection}
            refractConnection={refractConnection}
            bookOrbitSyncedAt={bookOrbitSyncedAt}
            refractSyncedAt={refractSyncedAt}
            prefs={prefs}
            banner={banner}
            bookOrbitNotice={bookOrbitNotice}
            refractNotice={refractNotice}
            onClearBookOrbitNotice={() => setBookOrbitNotice(null)}
            onClearRefractNotice={() => setRefractNotice(null)}
            onRefreshBooks={async () => {
              if (connection) await loadLiveBooks(connection);
            }}
            onToggleModule={handleToggleModule}
            onConnectApiKey={(url, key) =>
              establishConnection({ serverUrl: url, authKind: 'apiKey', token: key.trim() }, 'Connected to BookOrbit')
            }
            onConnectServerKey={(url) =>
              establishConnection({ serverUrl: url, authKind: 'serverKey', token: '' }, 'Connected using server API key')
            }
            onConnectLogin={async (url, user, pass) => {
              const res = await loginWithPassword(url, user, pass);
              await establishConnection(
                { serverUrl: url, authKind: 'bearer', token: res.accessToken, username: user },
                `Signed in to BookOrbit as ${user}`
              );
            }}
            onDisconnect={() => {
              setConnection(null);
              saveConnection(null);
              clearBookOrbitCache();
              setBookOrbitSyncedAt(null);
              setErrorMessage(null);
              setBookOrbitNotice('Switched back to Demo Library.');
              setBooks(createDemoBooks());
            }}
            onResetDemo={() => {
              const demo = createDemoBooks();
              const seed = createSeedDraft();
              const nextDrafts = { ...bookDrafts, [seed.attemptId]: seed };
              setBooks(demo);
              setBookDrafts(nextDrafts);
              saveDrafts(nextDrafts);
              setBanner('Demo Library reset with fresh sample books.');
            }}
            onConnectRefract={handleConnectRefract}
            onRefreshRefract={async () => {
              if (refractConnection) await loadRefractLibraries(refractConnection, refractBreakdowns);
            }}
            onDisconnectRefract={() => {
              setRefractConnection(null);
              saveRefractConnection(null);
              clearRefractCache();
              setRefractModuleItems(null);
              setRefractSyncedAt(null);
              setRefractError(null);
              const savedLocal = loadLocalModuleItems();
              setLocalModuleItems(savedLocal);
              ensureLocalModuleSeeded('movies');
              ensureLocalModuleSeeded('games');
              setRefractNotice('Disconnected from Refract. Movies and Games are using local libraries.');
            }}
            onResetLocalModule={(id) => {
              const mod = getModule(id);
              const fresh = mod.sampleItems();
              setLocalModuleItems((prev) => {
                const next = { ...prev, [id]: fresh };
                saveLocalModuleItems(next);
                return next;
              });
              const seed = mod.initialSeedDraft();
              if (seed) {
                setModuleDrafts((prev) => {
                  const filtered = Object.fromEntries(Object.entries(prev).filter(([, v]) => v.moduleId !== id));
                  const next = { ...filtered, [seed.key]: seed };
                  saveModuleDrafts(next);
                  return next;
                });
              }
              setBanner(`${mod.displayName} reset with sample ${mod.itemNounPlural}.`);
            }}
            onUpdatePrefs={setPrefs}
          />
        )}
      </main>

      <nav className="bottom-nav" aria-label="Primary navigation">
        <button type="button" className={`nav-item ${tab === 'toRate' ? 'active' : ''}`} onClick={() => setTab('toRate')}>
          <ModuleIcon id={activeModuleId} size={22} />
          <span>To Rate</span>
        </button>
        <button type="button" className={`nav-item ${tab === 'history' ? 'active' : ''}`} onClick={() => setTab('history')}>
          <SealCheckIcon size={22} />
          <span>History</span>
        </button>
        <button type="button" className={`nav-item ${tab === 'server' ? 'active' : ''}`} onClick={() => setTab('server')}>
          <SlidersIcon size={22} />
          <span>Settings</span>
        </button>
      </nav>

      {showAddModal && (
        <AddItemModal moduleDef={activeModule} onClose={() => setShowAddModal(false)} onAdd={handleAddLocalItem} />
      )}

      {detailItem && (
        <BookDetailModal
          item={allItemsByModule[detailItem.moduleId].find((i) => i.id === detailItem.id) ?? detailItem}
          moduleDef={getModule(detailItem.moduleId)}
          connection={connection}
          isRefractLive={Boolean(refractConnection && detailItem.refractId)}
          onClose={() => setDetailItem(null)}
          onRerate={(entry) => setActiveRatingItem(entry)}
          onRemoveRating={handleRemoveRating}
        />
      )}

      {activeRatingItem && (
        <RatingStudio
          key={activeRatingItem.id}
          item={activeRatingItem}
          moduleDef={studioModule}
          connection={connection}
          saveLabel={studioSaveLabel}
          destinationLabel={studioDestLabel}
          initialDraft={mergedDrafts[draftKey(activeRatingItem.moduleId, activeRatingItem.id)]}
          hapticsEnabled={prefs.hapticsEnabled}
          showVibeHelperByDefault={prefs.showVibeHelperByDefault}
          nextItemAfterCurrent={nextItemAfterCurrent}
          onSaveDraft={handleSaveDraft}
          onCommitRating={handleCommitRating}
          onClose={() => setActiveRatingItem(null)}
          onRateNext={(next) => setActiveRatingItem(next)}
        />
      )}
    </div>
  );
}
