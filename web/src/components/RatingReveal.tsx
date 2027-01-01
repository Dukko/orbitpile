import React, { useState } from 'react';
import {
  CAWPILE_SLOTS,
  cawpileScore,
  cawpileStars,
  formatCawpileScore,
  formatStars,
  isCompleteScores,
  vibeBandFor,
  type CawpileSlot,
  type PartialCawpileScores,
} from '../lib/cawpile';
import { getModuleGuide, getModuleVariant, refractValueForStars, type MediaItem, type ModuleDefinition } from '../lib/modules';
import { AlertIcon, ArrowRightIcon, ChevronIcon, SealCheckIcon, StarRating } from './Icons';

interface RatingRevealProps {
  item: MediaItem;
  moduleDef: ModuleDefinition;
  variantId: string;
  scores: PartialCawpileScores;
  saveLabel: string;
  destinationLabel: string;
  didSave: boolean;
  nextItemAfterCurrent: MediaItem | null;
  onEditSlot: (slot: CawpileSlot) => void;
  onSave: (variantId: string, scores: Record<CawpileSlot, number>) => Promise<void>;
  onDone: () => void;
  onRateNext: (next: MediaItem) => void;
}

export const RatingReveal: React.FC<RatingRevealProps> = ({
  item,
  moduleDef,
  variantId,
  scores,
  saveLabel,
  destinationLabel,
  didSave,
  nextItemAfterCurrent,
  onEditSlot,
  onSave,
  onDone,
  onRateNext,
}) => {
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const complete = isCompleteScores(scores) ? scores : null;
  const score = complete ? cawpileScore(complete) : 0;
  const stars = cawpileStars(score);
  const variant = getModuleVariant(moduleDef, variantId);

  const handleSave = async () => {
    if (!complete) return;
    setSaving(true);
    setError(null);
    try {
      await onSave(variantId, complete);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to save rating.');
    } finally {
      setSaving(false);
    }
  };

  if (didSave) {
    return (
      <div style={{ textAlign: 'center', padding: '44px 12px 24px', display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 14 }}>
        <div
          style={{
            width: 92,
            height: 92,
            borderRadius: '50%',
            background: 'var(--teal-tint)',
            color: 'var(--teal)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
          }}
        >
          <SealCheckIcon size={50} />
        </div>
        <h2 style={{ margin: 0, fontSize: '2rem', fontWeight: 900 }}>Stamped &amp; Saved!</h2>
        <p style={{ margin: 0, color: 'var(--secondary-ink)', maxWidth: 420 }}>
          {item.title} is rated {formatCawpileScore(score)} / 10 ({formatStars(stars)} stars).
        </p>
        <div style={{ width: '100%', maxWidth: 380, display: 'flex', flexDirection: 'column', gap: 10, marginTop: 12 }}>
          {nextItemAfterCurrent && (
            <button type="button" className="btn-primary" onClick={() => onRateNext(nextItemAfterCurrent)}>
              Rate Next: {nextItemAfterCurrent.title}
              <ArrowRightIcon size={16} />
            </button>
          )}
          <button type="button" className="btn-secondary" style={{ width: '100%' }} onClick={onDone}>
            Done for now
          </button>
        </div>
      </div>
    );
  }

  return (
    <div className="reveal-layout">
      <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
        <div className="zine-hero reveal-score-card">
          <div style={{ fontSize: '0.92rem', fontWeight: 800, color: 'var(--cobalt)', marginBottom: 6 }}>
            Your CAWPILE Score
          </div>
          <div style={{ display: 'inline-flex', alignItems: 'baseline', gap: 5, marginBottom: 8 }}>
            <span className="reveal-number">{formatCawpileScore(score)}</span>
            <span className="tnum" style={{ fontSize: '1.15rem', fontWeight: 700, color: 'var(--secondary-ink)' }}>
              / 10
            </span>
          </div>
          <div style={{ marginBottom: 6 }}>
            <StarRating stars={stars} size={22} />
          </div>
          <div style={{ fontSize: '0.94rem', fontWeight: 800, color: 'var(--coral)', marginBottom: 6 }}>
            {destinationLabel === 'Refract'
              ? `${formatStars(stars)} stars (${refractValueForStars(stars)}/10) in Refract`
              : destinationLabel === 'BookOrbit'
                ? `${formatStars(stars)} stars in BookOrbit`
                : `${formatStars(stars)} stars`}
          </div>
          <div style={{ fontSize: '0.8rem', color: 'var(--secondary-ink)' }}>
            Average rounded to a whole number, then halved into 0.5-5 stars.
          </div>
        </div>

        {error && (
          <div className="banner error" role="alert">
            <AlertIcon />
            <div>
              <div style={{ fontWeight: 700 }}>{error}</div>
              <div style={{ fontSize: '0.8rem', color: 'var(--secondary-ink)', marginTop: 2 }}>
                Your scores are still safely saved as a draft.
              </div>
            </div>
          </div>
        )}

        <button type="button" className="btn-primary" onClick={handleSave} disabled={saving || !complete}>
          <SealCheckIcon size={18} />
          {saving ? 'Saving...' : saveLabel}
        </button>
      </div>

      <div>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 8 }}>
          <strong style={{ fontSize: '0.9rem', color: 'var(--cobalt)' }}>Tap any letter to adjust</strong>
          <span className="meta-chip">{variant.displayName}</span>
        </div>
        <div className="stack-list">
          {CAWPILE_SLOTS.map((slot) => {
            const val = scores[slot] ?? 0;
            const band = vibeBandFor(val);
            const guide = getModuleGuide(moduleDef, variantId, slot);
            return (
              <button key={slot} type="button" className="zine-card breakdown-row" onClick={() => onEditSlot(slot)}>
                <span className={`letter-badge band-${band}`}>{slot.toUpperCase()}</span>
                <span style={{ flex: 1, fontWeight: 700 }}>{guide.name}</span>
                <span className="tnum" style={{ fontWeight: 900, fontSize: '1.05rem' }}>{val}</span>
                <span style={{ color: 'var(--secondary-ink)', display: 'inline-flex' }}>
                  <ChevronIcon direction="right" />
                </span>
              </button>
            );
          })}
        </div>
      </div>
    </div>
  );
};
