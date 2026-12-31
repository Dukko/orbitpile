import React, { useMemo, useState } from 'react';
import { formatCawpileScore } from '../lib/cawpile';
import { effectiveStars, formatFinishedDate, isStarsOnly, isUnrated, type ReadingHistoryItem } from '../lib/demoBooks';
import type { ConnectionSettings } from '../lib/api';
import { BookCover } from './BookCover';
import { MiniCawpileStrip } from './CawpileRail';
import { SearchIcon, StarRating } from './Icons';

type HistoryFilter = 'all' | 'cawpile' | 'unrated' | 'stars';

interface HistoryViewProps {
  connection: ConnectionSettings | null;
  items: ReadingHistoryItem[];
  onSelectBook: (item: ReadingHistoryItem) => void;
}

export const HistoryView: React.FC<HistoryViewProps> = ({ connection, items, onSelectBook }) => {
  const [filter, setFilter] = useState<HistoryFilter>('all');
  const [search, setSearch] = useState('');

  const filtered = useMemo(() => {
    const query = search.trim().toLowerCase();
    return items.filter((item) => {
      if (filter === 'cawpile' && !item.cawpile) return false;
      if (filter === 'unrated' && !isUnrated(item)) return false;
      if (filter === 'stars' && !isStarsOnly(item)) return false;
      if (!query) return true;
      return (item.title ?? '').toLowerCase().includes(query) || item.authors.join(' ').toLowerCase().includes(query);
    });
  }, [items, filter, search]);

  return (
    <div>
      <div className="page-header">
        <h1 className="page-title">History</h1>
      </div>

      <div className="search-box">
        <SearchIcon className="search-icon" />
        <input
          type="search"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Search title or author"
          aria-label="Search title or author"
        />
      </div>

      <div className="segmented" role="tablist" aria-label="Filter books" style={{ marginBottom: 14 }}>
        {(
          [
            ['all', 'All'],
            ['cawpile', 'CAWPILE'],
            ['unrated', 'Unrated'],
            ['stars', 'Stars'],
          ] as const
        ).map(([id, label]) => (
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
          <div style={{ fontWeight: 800, marginBottom: 4 }}>No books match this filter</div>
          <div style={{ color: 'var(--secondary-ink)', fontSize: '0.9rem' }}>
            Try switching filters or clearing your search.
          </div>
        </div>
      ) : (
        <div className="stack-list">
          {filtered.map((item) => {
            const stars = effectiveStars(item);
            const finished = formatFinishedDate(item.endedOn);
            return (
              <button
                key={item.id}
                type="button"
                className="zine-card"
                style={{ width: '100%', textAlign: 'left', cursor: 'pointer' }}
                onClick={() => onSelectBook(item)}
              >
                <div style={{ display: 'flex', gap: 12, alignItems: 'center' }}>
                  <BookCover item={item} connection={connection} width={48} height={70} radius={7} />
                  <div className="queue-row-text">
                    <div className="queue-row-title">{item.title || 'Untitled Book'}</div>
                    <div className="queue-row-sub">{item.authors.join(', ') || 'Unknown Author'}</div>
                    {finished && (
                      <div style={{ fontSize: '0.76rem', color: 'var(--secondary-ink)', marginTop: 2 }}>
                        Finished {finished}
                      </div>
                    )}
                  </div>
                  {item.cawpile ? (
                    <div style={{ textAlign: 'right', flexShrink: 0 }}>
                      <div className="tnum" style={{ fontSize: '1.25rem', fontWeight: 900, color: 'var(--cobalt)' }}>
                        {formatCawpileScore(item.cawpile.score)}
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
                {item.cawpile && <MiniCawpileStrip scores={item.cawpile.scores} tight />}
              </button>
            );
          })}
        </div>
      )}
    </div>
  );
};
