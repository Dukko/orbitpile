import React from 'react';
import { formatStars } from '../lib/cawpile';
import { getSlotName } from '../lib/cawpileGuide';
import { effectiveStars, formatFinishedDate, type CawpileDraft, type ReadingHistoryItem } from '../lib/demoBooks';
import type { ConnectionSettings } from '../lib/api';
import { BookCover } from './BookCover';
import { MiniCawpileStrip } from './CawpileRail';
import { AlertIcon, ArrowRightIcon, PlayIcon, SealCheckIcon } from './Icons';

interface ToRateViewProps {
  connection: ConnectionSettings | null;
  isDemo: boolean;
  items: ReadingHistoryItem[];
  drafts: Record<number, CawpileDraft>;
  errorMessage: string | null;
  onStartRating: (item: ReadingHistoryItem) => void;
  onOpenServer: () => void;
  onOpenHistory: () => void;
}

export const ToRateView: React.FC<ToRateViewProps> = ({
  connection,
  isDemo,
  items,
  drafts,
  errorMessage,
  onStartRating,
  onOpenServer,
  onOpenHistory,
}) => {
  const draftItems = items
    .filter((i) => drafts[i.id])
    .sort((a, b) => (drafts[b.id]?.updatedAt ?? '').localeCompare(drafts[a.id]?.updatedAt ?? ''));
  const unratedItems = items.filter((i) => !drafts[i.id] && !i.cawpile && effectiveStars(i) === null);
  const starsOnlyItems = items.filter((i) => !drafts[i.id] && !i.cawpile && effectiveStars(i) !== null);
  const featured = draftItems[0] ?? unratedItems[0] ?? starsOnlyItems[0] ?? null;
  const otherDrafts = draftItems.filter((i) => i.id !== featured?.id);
  const remainingUnrated = unratedItems.filter((i) => i.id !== featured?.id);
  const upgrades = starsOnlyItems.filter((i) => i.id !== featured?.id);

  const featuredDraft = featured ? drafts[featured.id] : undefined;
  const featuredCta = featuredDraft
    ? `Resume at ${getSlotName(featuredDraft.currentSlot, featuredDraft.variant)}`
    : featured && !featured.cawpile && effectiveStars(featured) !== null
      ? 'Upgrade with CAWPILE'
      : 'Start CAWPILE Rating';

  return (
    <div>
      <div className="page-header">
        <h1 className="page-title">To Rate</h1>
        <button type="button" className="status-pill" onClick={onOpenServer}>
          <span className={`status-dot ${isDemo ? '' : 'live'}`} />
          {isDemo ? 'Demo Library' : 'BookOrbit Live'}
        </button>
      </div>

      {errorMessage && (
        <div className="banner error" role="alert">
          <AlertIcon />
          <span>{errorMessage}</span>
        </div>
      )}

      {featured ? (
        <section className="zine-hero" aria-label="Up next to rate">
          <div className="hero-book-row">
            <BookCover item={featured} connection={connection} width={78} height={114} radius={9} />
            <div style={{ flex: 1, minWidth: 0 }}>
              <h2 className="hero-book-title">{featured.title || 'Untitled Book'}</h2>
              <p className="hero-book-author">{featured.authors.join(', ') || 'Unknown Author'}</p>
              <div className="chip-row">
                {featuredDraft && (
                  <span className="meta-chip accent">
                    {Object.keys(featuredDraft.scores).length}/7 saved
                  </span>
                )}
                {!featuredDraft && effectiveStars(featured) !== null && (
                  <span className="meta-chip accent">
                    {formatStars(effectiveStars(featured)!)} stars only
                  </span>
                )}
                {formatFinishedDate(featured.endedOn) && (
                  <span className="meta-chip">{formatFinishedDate(featured.endedOn)}</span>
                )}
                {featured.pageCount && featured.pageCount > 0 ? (
                  <span className="meta-chip">{featured.pageCount} pp</span>
                ) : featured.format === 'audiobook' ? (
                  <span className="meta-chip">Audio</span>
                ) : null}
              </div>
            </div>
          </div>

          <MiniCawpileStrip
            scores={featuredDraft?.scores ?? {}}
            activeSlot={featuredDraft?.currentSlot ?? 'c'}
          />

          <button type="button" className="btn-primary space-between" onClick={() => onStartRating(featured)}>
            <span style={{ display: 'inline-flex', alignItems: 'center', gap: 8 }}>
              {featuredDraft ? <PlayIcon size={15} /> : <SealCheckIcon size={18} />}
              {featuredCta}
            </span>
            <ArrowRightIcon size={18} />
          </button>
        </section>
      ) : (
        <section className="zine-card" style={{ textAlign: 'center', padding: '36px 20px' }}>
          <div style={{ color: 'var(--teal)', display: 'inline-flex', marginBottom: 10 }}>
            <SealCheckIcon size={46} />
          </div>
          <h2 style={{ margin: '0 0 6px', fontSize: '1.25rem' }}>Every finished book is rated</h2>
          <p style={{ margin: '0 0 18px', color: 'var(--secondary-ink)' }}>
            You're all caught up. You can revisit or change any rating in History.
          </p>
          <button
            type="button"
            className="btn-primary"
            style={{ width: 'auto', padding: '0 22px', background: 'var(--cobalt-solid)' }}
            onClick={onOpenHistory}
          >
            Browse History
          </button>
        </section>
      )}

      {otherDrafts.length > 0 && (
        <section className="section-block">
          <div className="section-header">
            <h2 className="section-title">Saved Drafts</h2>
            <span className="section-count">{otherDrafts.length}</span>
          </div>
          <div className="stack-list">
            {otherDrafts.map((item) => (
              <QueueRow
                key={item.id}
                item={item}
                connection={connection}
                badge={`${Object.keys(drafts[item.id]?.scores ?? {}).length}/7`}
                coral
                onClick={() => onStartRating(item)}
              />
            ))}
          </div>
        </section>
      )}

      {remainingUnrated.length > 0 && (
        <section className="section-block">
          <div className="section-header">
            <h2 className="section-title">Finished Recently</h2>
            <span className="section-count">{remainingUnrated.length}</span>
          </div>
          <div className="stack-list">
            {remainingUnrated.map((item) => (
              <QueueRow
                key={item.id}
                item={item}
                connection={connection}
                badge="Rate"
                onClick={() => onStartRating(item)}
              />
            ))}
          </div>
        </section>
      )}

      {upgrades.length > 0 && (
        <section className="section-block">
          <div className="section-header">
            <h2 className="section-title">Upgrade Stars to CAWPILE</h2>
            <span className="section-count">{upgrades.length}</span>
          </div>
          <div className="stack-list">
            {upgrades.map((item) => (
              <QueueRow
                key={item.id}
                item={item}
                connection={connection}
                stars={effectiveStars(item) ?? 0}
                coral
                onClick={() => onStartRating(item)}
              />
            ))}
          </div>
        </section>
      )}
    </div>
  );
};

const QueueRow: React.FC<{
  item: ReadingHistoryItem;
  connection: ConnectionSettings | null;
  badge?: string;
  stars?: number;
  coral?: boolean;
  onClick: () => void;
}> = ({ item, connection, badge, stars, coral, onClick }) => {
  const finished = formatFinishedDate(item.endedOn);
  const sub = finished ? `${item.authors.join(', ') || 'Unknown Author'} · ${finished}` : item.authors.join(', ') || 'Unknown Author';
  return (
    <button type="button" className="zine-card queue-row" onClick={onClick}>
      <BookCover item={item} connection={connection} width={46} height={68} radius={7} />
      <div className="queue-row-text">
        <div className="queue-row-title">{item.title || 'Untitled Book'}</div>
        <div className="queue-row-sub">{sub}</div>
      </div>
      <span className={`pill-tag ${coral ? 'coral' : ''}`}>
        {stars !== undefined ? (
          <>
            <svg width={13} height={13} viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
              <path d="m12 2.5 2.9 6.1 6.6.8-4.9 4.6 1.3 6.5L12 17.3 6.1 20.5l1.3-6.5-4.9-4.6 6.6-.8Z" />
            </svg>
            {formatStars(stars)}
          </>
        ) : (
          badge
        )}
      </span>
    </button>
  );
};
