import React from 'react';
import { formatStars } from '../lib/cawpile';
import { formatFinishedDate } from '../lib/demoBooks';
import type { ConnectionSettings } from '../lib/api';
import { getModuleGuide, type MediaItem, type ModuleDefinition, type ModuleDraft, type RatingModuleId } from '../lib/modules';
import { BookCover } from './BookCover';
import { MiniCawpileStrip } from './CawpileRail';
import { AlertIcon, ArrowRightIcon, PlayIcon, PlusIcon, SealCheckIcon } from './Icons';
import { ModuleSwitcher } from './ModuleSwitcher';

interface ToRateViewProps {
  enabledModules: ModuleDefinition[];
  activeModule: ModuleDefinition;
  queueCounts: Record<RatingModuleId, number>;
  connection: ConnectionSettings | null;
  statusLabel: string;
  isLive: boolean;
  items: MediaItem[];
  drafts: Record<string, ModuleDraft>;
  errorMessage: string | null;
  canManualAdd: boolean;
  onSelectModule: (id: RatingModuleId) => void;
  onOpenAdd: () => void;
  onStartRating: (item: MediaItem) => void;
  onOpenServer: () => void;
  onOpenHistory: () => void;
}

export const ToRateView: React.FC<ToRateViewProps> = ({
  enabledModules,
  activeModule,
  queueCounts,
  connection,
  statusLabel,
  isLive,
  items,
  drafts,
  errorMessage,
  canManualAdd,
  onSelectModule,
  onOpenAdd,
  onStartRating,
  onOpenServer,
  onOpenHistory,
}) => {
  const getDraft = (item: MediaItem) => drafts[`${item.moduleId}::${item.id}`];

  const draftItems = items
    .filter((i) => Boolean(getDraft(i)))
    .sort((a, b) => (getDraft(b)?.updatedAt ?? '').localeCompare(getDraft(a)?.updatedAt ?? ''));
  const unratedItems = items.filter((i) => !getDraft(i) && !i.rating && i.existingStars === null);
  const starsOnlyItems = items.filter((i) => !getDraft(i) && !i.rating && i.existingStars !== null);
  const featured = draftItems[0] ?? unratedItems[0] ?? starsOnlyItems[0] ?? null;
  const otherDrafts = draftItems.filter((i) => i.id !== featured?.id);
  const remainingUnrated = unratedItems.filter((i) => i.id !== featured?.id);
  const upgrades = starsOnlyItems.filter((i) => i.id !== featured?.id);

  const featuredDraft = featured ? getDraft(featured) : undefined;
  const featuredCta = featuredDraft
    ? `Resume at ${getModuleGuide(activeModule, featuredDraft.variantId, featuredDraft.currentSlot).name}`
    : featured && !featured.rating && featured.existingStars !== null
      ? 'Upgrade with CAWPILE'
      : 'Start CAWPILE Rating';

  return (
    <div>
      <div className="page-header">
        <h1 className="page-title">To Rate</h1>
        <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
          {canManualAdd && (
            <button
              type="button"
              className="icon-btn"
              onClick={onOpenAdd}
              aria-label={`Add ${activeModule.itemNounSingular}`}
              title={`Add ${activeModule.itemNounSingular}`}
            >
              <PlusIcon size={18} />
            </button>
          )}
          <button type="button" className="status-pill" onClick={onOpenServer}>
            <span className={`status-dot ${isLive ? 'live' : ''}`} />
            {statusLabel}
          </button>
        </div>
      </div>

      <ModuleSwitcher
        modules={enabledModules}
        activeModuleId={activeModule.id}
        queueCounts={queueCounts}
        onSelect={onSelectModule}
      />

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
              <h2 className="hero-book-title">{featured.title}</h2>
              <p className="hero-book-author">{featured.subtitle}</p>
              <div className="chip-row">
                {featuredDraft && (
                  <span className="meta-chip accent">
                    {Object.keys(featuredDraft.scores).length}/7 saved
                  </span>
                )}
                {!featuredDraft && featured.existingStars !== null && (
                  <span className="meta-chip accent">
                    {formatStars(featured.existingStars)} stars only
                  </span>
                )}
                {formatFinishedDate(featured.completedOn) && (
                  <span className="meta-chip">{formatFinishedDate(featured.completedOn)}</span>
                )}
                {featured.metadataChips.slice(0, 2).map((chip) => (
                  <span key={chip} className="meta-chip">{chip}</span>
                ))}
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
          <h2 style={{ margin: '0 0 6px', fontSize: '1.25rem' }}>Every finished {activeModule.itemNounSingular} is rated</h2>
          <p style={{ margin: '0 0 18px', color: 'var(--secondary-ink)' }}>
            You're all caught up. You can revisit or change any rating in History.
          </p>
          <div style={{ display: 'flex', justifyContent: 'center', gap: 10, flexWrap: 'wrap' }}>
            {canManualAdd && (
              <button type="button" className="btn-primary" style={{ width: 'auto', padding: '0 22px' }} onClick={onOpenAdd}>
                Add {activeModule.itemNounSingular.charAt(0).toUpperCase() + activeModule.itemNounSingular.slice(1)}
              </button>
            )}
            <button
              type="button"
              className="btn-primary"
              style={{ width: 'auto', padding: '0 22px', background: 'var(--cobalt-solid)' }}
              onClick={onOpenHistory}
            >
              Browse History
            </button>
          </div>
        </section>
      )}

      {otherDrafts.length > 0 && (
        <section className="section-block">
          <div className="section-header">
            <h2 className="section-title">Saved Drafts</h2>
            <span className="section-count">{otherDrafts.length}</span>
          </div>
          <div className="queue-grid">
            {otherDrafts.map((item) => (
              <QueueRow
                key={item.id}
                item={item}
                connection={connection}
                badge={`${Object.keys(getDraft(item)?.scores ?? {}).length}/7`}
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
            <h2 className="section-title">
              {activeModule.id === 'games'
                ? 'Recently Played'
                : activeModule.id === 'movies'
                  ? 'Watched Recently'
                  : 'Finished Recently'}
            </h2>
            <span className="section-count">{remainingUnrated.length}</span>
          </div>
          <div className="queue-grid">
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
          <div className="queue-grid">
            {upgrades.map((item) => (
              <QueueRow
                key={item.id}
                item={item}
                connection={connection}
                stars={item.existingStars ?? 0}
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
  item: MediaItem;
  connection: ConnectionSettings | null;
  badge?: string;
  stars?: number;
  coral?: boolean;
  onClick: () => void;
}> = ({ item, connection, badge, stars, coral, onClick }) => {
  const finished = formatFinishedDate(item.completedOn);
  return (
    <button type="button" className="zine-card queue-row" onClick={onClick}>
      <BookCover item={item} connection={connection} width={46} height={68} radius={7} />
      <div className="queue-row-text">
        <div className="queue-row-title">{item.title}</div>
        <div className="queue-row-sub">{item.subtitle}</div>
        {finished && (
          <div style={{ fontSize: '0.75rem', color: 'var(--secondary-ink)', marginTop: 1 }}>{finished}</div>
        )}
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
