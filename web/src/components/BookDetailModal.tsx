import React, { useState } from 'react';
import { CAWPILE_SLOTS, formatCawpileScore, vibeBandFor } from '../lib/cawpile';
import type { ConnectionSettings } from '../lib/api';
import { getModuleGuide, getModuleVariant, type MediaItem, type ModuleDefinition } from '../lib/modules';
import { BookCover } from './BookCover';
import { AlertIcon, StarRating } from './Icons';

interface BookDetailModalProps {
  item: MediaItem;
  moduleDef: ModuleDefinition;
  connection: ConnectionSettings | null;
  isRefractLive: boolean;
  onClose: () => void;
  onRerate: (item: MediaItem) => void;
  onRemoveRating: (item: MediaItem) => Promise<void>;
}

export const BookDetailModal: React.FC<BookDetailModalProps> = ({
  item,
  moduleDef,
  connection,
  isRefractLive,
  onClose,
  onRerate,
  onRemoveRating,
}) => {
  const [confirmRemove, setConfirmRemove] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const stars = item.existingStars;
  const noun = moduleDef.itemNounSingular;
  const capNoun = noun.charAt(0).toUpperCase() + noun.slice(1);

  const handleDelete = async () => {
    setBusy(true);
    setError(null);
    try {
      await onRemoveRating(item);
      onClose();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to remove CAWPILE rating.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="modal-backdrop" role="dialog" aria-modal="true" aria-label={item.title} onClick={onClose}>
      <div className="modal-sheet" onClick={(e) => e.stopPropagation()}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 14 }}>
          <h2 style={{ margin: 0, fontSize: '1.1rem', fontWeight: 800 }}>{capNoun} Rating</h2>
          <button type="button" className="text-btn" onClick={onClose}>
            Done
          </button>
        </div>

        <div className="hero-book-row">
          <BookCover item={item} connection={connection} width={72} height={106} radius={9} />
          <div style={{ flex: 1, minWidth: 0 }}>
            <div style={{ fontSize: '1.2rem', fontWeight: 800, lineHeight: 1.2 }}>{item.title}</div>
            <div style={{ color: 'var(--secondary-ink)', margin: '4px 0 8px' }}>{item.subtitle}</div>
            {item.rating && (
              <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 6 }}>
                <span className="tnum" style={{ fontSize: '1.15rem', fontWeight: 900, color: 'var(--cobalt)' }}>
                  {formatCawpileScore(item.rating.score)} / 10
                </span>
                <span className="meta-chip">{getModuleVariant(moduleDef, item.rating.variantId).displayName}</span>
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

        {item.rating ? (
          <div className="stack-list" style={{ marginBottom: 16 }}>
            {CAWPILE_SLOTS.map((slot) => {
              const score = item.rating!.scores[slot];
              const band = vibeBandFor(score);
              const guide = getModuleGuide(moduleDef, item.rating!.variantId, slot);
              return (
                <div key={slot} className="zine-card" style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '9px 12px' }}>
                  <span className={`letter-badge band-${band}`}>{slot.toUpperCase()}</span>
                  <span style={{ flex: 1, fontWeight: 700 }}>{guide.name}</span>
                  <span className="tnum" style={{ fontWeight: 900, fontSize: '1.05rem' }}>{score}</span>
                  <span className="tnum" style={{ color: 'var(--secondary-ink)', fontSize: '0.8rem' }}>/ 10</span>
                </div>
              );
            })}
          </div>
        ) : (
          <div className="zine-card" style={{ marginBottom: 16, color: 'var(--secondary-ink)', fontSize: '0.92rem' }}>
            This {noun} does not have a CAWPILE breakdown yet. Rate it step by step whenever you are ready.
          </div>
        )}

        <button type="button" className="btn-primary" onClick={() => { onClose(); onRerate(item); }}>
          {item.rating ? 'Re-rate with CAWPILE' : 'Rate with CAWPILE'}
        </button>

        {item.rating && !confirmRemove && (
          <button type="button" className="btn-danger-ghost" style={{ marginTop: 8 }} onClick={() => setConfirmRemove(true)}>
            Remove CAWPILE Breakdown
          </button>
        )}

        {confirmRemove && (
          <div className="zine-card" style={{ marginTop: 12, borderColor: 'var(--coral)' }}>
            <div style={{ fontWeight: 700, marginBottom: 4 }}>Remove CAWPILE breakdown?</div>
            <div style={{ fontSize: '0.86rem', color: 'var(--secondary-ink)', marginBottom: 10 }}>
              {moduleDef.id === 'books'
                ? 'BookOrbit keeps the existing star rating when you remove the 7-letter breakdown.'
                : isRefractLive && item.refractId
                  ? 'This removes your rating from Refract and clears the local 7-letter breakdown.'
                  : `This clears the saved breakdown and moves the ${noun} back to Unrated.`}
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
