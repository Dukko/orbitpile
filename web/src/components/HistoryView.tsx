import React, { useMemo, useState } from 'react';
import { formatCawpileScore } from '../lib/cawpile';
import { formatFinishedDate } from '../lib/demoBooks';
import type { ConnectionSettings } from '../lib/api';
import type { MediaItem, ModuleDefinition, RatingModuleId } from '../lib/modules';
import { BookCover } from './BookCover';
import { MiniCawpileStrip } from './CawpileRail';
import { SearchIcon, StarRating } from './Icons';
import { ModuleSwitcher } from './ModuleSwitcher';

type HistoryFilter = 'all' | 'cawpile' | 'unrated' | 'stars';

interface HistoryViewProps {
  enabledModules: ModuleDefinition[];
  activeModule: ModuleDefinition;
  queueCounts: Record<RatingModuleId, number>;
  connection: ConnectionSettings | null;
  items: MediaItem[];
  onSelectModule: (id: RatingModuleId) => void;
  onSelectItem: (item: MediaItem) => void;
}

export const HistoryView: React.FC<HistoryViewProps> = ({
  enabledModules,
  activeModule,
  queueCounts,
  connection,
  items,
  onSelectModule,
  onSelectItem,
}) => {
  const [filter, setFilter] = useState<HistoryFilter>('all');
  const [search, setSearch] = useState('');

  const hasStarsOnly = items.some((i) => !i.rating && i.existingStars !== null);

  const filtered = useMemo(() => {
    const query = search.trim().toLowerCase();
    return items.filter((item) => {
      if (filter === 'cawpile' && !item.rating) return false;
      if (filter === 'unrated' && (item.rating || item.existingStars !== null)) return false;
      if (filter === 'stars' && (item.rating || item.existingStars === null)) return false;
      if (!query) return true;
      return item.title.toLowerCase().includes(query) || item.subtitle.toLowerCase().includes(query);
    });
  }, [items, filter, search]);

  const filterOptions: Array<[HistoryFilter, string]> = hasStarsOnly
    ? [
        ['all', 'All'],
        ['cawpile', 'CAWPILE'],
        ['unrated', 'Unrated'],
        ['stars', 'Stars'],
      ]
    : [
        ['all', 'All'],
        ['cawpile', 'CAWPILE'],
        ['unrated', 'Unrated'],
      ];

  return (
    <div>
      <div className="page-header">
        <h1 className="page-title">History</h1>
      </div>

      <ModuleSwitcher
        modules={enabledModules}
        activeModuleId={activeModule.id}
        queueCounts={queueCounts}
        onSelect={(id) => {
          onSelectModule(id);
          setFilter('all');
        }}
      />

      <div className="search-box">
        <SearchIcon className="search-icon" />
        <input
          type="search"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder={`Search title or ${activeModule.creatorLabel.toLowerCase()}`}
          aria-label={`Search title or ${activeModule.creatorLabel.toLowerCase()}`}
        />
      </div>

      <div className="segmented" role="tablist" aria-label={`Filter ${activeModule.itemNounPlural}`} style={{ marginBottom: 14 }}>
        {filterOptions.map(([id, label]) => (
          <button
            key={id}
            type="button"
            role="tab"
            aria-selected={filter === id}
            className={`seg-btn ${filter === id ? 'active' : ''}`}
            onClick={() => setFilter(id)}
          >
            {label}
          </button>
        ))}
      </div>

      {filtered.length === 0 ? (
        <div className="zine-card" style={{ textAlign: 'center', padding: '36px 20px' }}>
          <div style={{ color: 'var(--secondary-ink)', marginBottom: 8 }}>
            <SearchIcon size={24} />
          </div>
          <div style={{ fontWeight: 800, marginBottom: 4 }}>No {activeModule.itemNounPlural} match this filter</div>
          <div style={{ color: 'var(--secondary-ink)', fontSize: '0.9rem' }}>
            Try switching filters or clearing your search.
          </div>
        </div>
      ) : (
        <div className="stack-list">
          {filtered.map((item) => {
            const stars = item.existingStars;
            const finished = formatFinishedDate(item.completedOn);
            return (
              <button
                key={item.id}
                type="button"
                className="zine-card"
                style={{ width: '100%', textAlign: 'left', cursor: 'pointer' }}
                onClick={() => onSelectItem(item)}
              >
                <div style={{ display: 'flex', gap: 12, alignItems: 'center' }}>
                  <BookCover item={item} connection={connection} width={48} height={70} radius={7} />
                  <div className="queue-row-text">
                    <div className="queue-row-title">{item.title}</div>
                    <div className="queue-row-sub">{item.subtitle}</div>
                    {finished && (
                      <div style={{ fontSize: '0.76rem', color: 'var(--secondary-ink)', marginTop: 2 }}>
                        {activeModule.id === 'games' ? 'Played' : activeModule.id === 'movies' ? 'Watched' : 'Finished'} {finished}
                      </div>
                    )}
                  </div>
                  {item.rating ? (
                    <div style={{ textAlign: 'right', flexShrink: 0 }}>
                      <div className="tnum" style={{ fontSize: '1.25rem', fontWeight: 900, color: 'var(--cobalt)' }}>
                        {formatCawpileScore(item.rating.score)}
                      </div>
                      {stars !== null && <StarRating stars={stars} size={13} />}
                    </div>
                  ) : stars !== null ? (
                    <div style={{ textAlign: 'right', flexShrink: 0 }}>
                      <StarRating stars={stars} size={13} />
                      <div style={{ fontSize: '0.72rem', fontWeight: 700, color: 'var(--coral)', marginTop: 3 }}>
                        Stars only
                      </div>
                    </div>
                  ) : (
                    <span className="pill-tag">Unrated</span>
                  )}
                </div>
                {item.rating && <MiniCawpileStrip scores={item.rating.scores} tight />}
              </button>
            );
          })}
        </div>
      )}
    </div>
  );
};
