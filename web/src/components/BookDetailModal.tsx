import React, { useState } from 'react';
import { CAWPILE_SLOTS, formatCawpileScore, vibeBandFor } from '../lib/cawpile';
import { getSlotName } from '../lib/cawpileGuide';
import { effectiveStars, type ReadingHistoryItem } from '../lib/demoBooks';
import type { ConnectionSettings } from '../lib/api';
import { BookCover } from './BookCover';
import { AlertIcon, StarRating } from './Icons';

interface BookDetailModalProps {
  item: ReadingHistoryItem;
  connection: ConnectionSettings | null;
  onClose: () => void;
  onRerate: (item: ReadingHistoryItem) => void;
  onRemoveCawpile: (item: ReadingHistoryItem) => Promise<void>;
}

export const BookDetailModal: React.FC<BookDetailModalProps> = ({
  item,
  connection,
  onClose,
  onRerate,
  onRemoveCawpile,
}) => {
  const [confirmRemove, setConfirmRemove] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const stars = effectiveStars(item);

  const handleDelete = async () => {
    setBusy(true);
    setError(null);
    try {
      await onRemoveCawpile(item);
      onClose();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to remove CAWPILE rating.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="modal-backdrop" role="dialog" aria-modal="true" aria-label={item.title || 'Book rating'} onClick={onClose}>
      <div className="modal-sheet" onClick={(e) => e.stopPropagation()}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 14 }}>
          <h2 style={{ margin: 0, fontSize: '1.1rem', fontWeight: 800 }}>Book Rating</h2>
          <button type="button" className="text-btn" onClick={onClose}>
            Done
          </button>
        </div>

        <div className="hero-book-row">
          <BookCover item={item} connection={connection} width={72} height={106} radius={9} />
          <div style={{ flex: 1, minWidth: 0 }}>
            <div style={{ fontSize: '1.2rem', fontWeight: 800, lineHeight: 1.2 }}>{item.title || 'Untitled Book'}</div>
            <div style={{ color: 'var(--secondary-ink)', margin: '4px 0 8px' }}>
              {item.authors.join(', ') || 'Unknown Author'}
            </div>
            {item.cawpile && (
              <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 6 }}>
                <span className="tnum" style={{ fontSize: '1.15rem', fontWeight: 900, color: 'var(--cobalt)' }}>
                  {formatCawpileScore(item.cawpile.score)} / 10
                </span>
                <span className="meta-chip">{item.cawpile.variant === 'fiction' ? 'Fiction' : 'Non-fiction'}</span>
              </div>
            )}
            {stars !== null && <StarRating stars={stars} size={17} />}
          </div>
        </div>

        {error && (
          <div className="banner error">
            <AlertIcon />
            <span>{error}</span>
          </div>
        )}

        {item.cawpile ? (
          <div className="stack-list" style={{ marginBottom: 16 }}>
            {CAWPILE_SLOTS.map((slot) => {
              const score = item.cawpile!.scores[slot];
              const band = vibeBandFor(score);
              return (
                <div key={slot} className="zine-card" style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '9px 12px' }}>
                  <span className={`letter-badge band-${band}`}>{slot.toUpperCase()}</span>
                  <span style={{ flex: 1, fontWeight: 700 }}>{getSlotName(slot, item.cawpile!.variant)}</span>
                  <span className="tnum" style={{ fontWeight: 900, fontSize: '1.05rem' }}>{score}</span>
                  <span className="tnum" style={{ color: 'var(--secondary-ink)', fontSize: '0.8rem' }}>/ 10</span>
                </div>
              );
            })}
          </div>
        ) : (
          <div className="zine-card" style={{ marginBottom: 16, color: 'var(--secondary-ink)', fontSize: '0.92rem' }}>
            This book does not have a CAWPILE breakdown yet. Rate it step by step whenever you are ready.
          </div>
        )}

        <button type="button" className="btn-primary" onClick={() => { onClose(); onRerate(item); }}>
          {item.cawpile ? 'Re-rate with CAWPILE' : 'Rate with CAWPILE'}
        </button>

        {item.cawpile && !confirmRemove && (
          <button type="button" className="btn-danger-ghost" style={{ marginTop: 8 }} onClick={() => setConfirmRemove(true)}>
            Remove CAWPILE Breakdown
          </button>
        )}

        {confirmRemove && (
          <div className="zine-card" style={{ marginTop: 12, borderColor: 'var(--coral)' }}>
            <div style={{ fontWeight: 700, marginBottom: 4 }}>Remove CAWPILE breakdown?</div>
            <div style={{ fontSize: '0.86rem', color: 'var(--secondary-ink)', marginBottom: 10 }}>
              BookOrbit keeps the existing star rating when you remove the 7-letter breakdown.
            </div>
            <div style={{ display: 'flex', gap: 8 }}>
              <button type="button" className="btn-secondary" style={{ flex: 1 }} onClick={() => setConfirmRemove(false)} disabled={busy}>
                Cancel
              </button>
              <button type="button" className="btn-primary" style={{ flex: 1 }} onClick={handleDelete} disabled={busy}>
                {busy ? 'Removing...' : 'Remove'}
              </button>
            </div>
          </div>
        )}
      </div>
    </div>
  );
};
