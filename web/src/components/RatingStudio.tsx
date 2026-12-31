import React, { useRef, useState } from 'react';
import {
  bandRangeLabel,
  CAWPILE_SLOTS,
  isCompleteScores,
  VIBE_BANDS,
  vibeBandFor,
  type CawpileSlot,
  type CawpileVariant,
  type PartialCawpileScores,
  type SaveCawpileRequest,
  type VibeBand,
} from '../lib/cawpile';
import { getSlotGuide, getSlotName } from '../lib/cawpileGuide';
import type { CawpileDraft, ReadingHistoryItem } from '../lib/demoBooks';
import type { ConnectionSettings } from '../lib/api';
import { pulseHaptic } from '../lib/storage';
import { BookCover } from './BookCover';
import { CawpileRail } from './CawpileRail';
import { GesturalScoreTrack } from './GesturalScoreTrack';
import { ArrowLeftIcon, ArrowRightIcon, ChevronIcon, HelpCircleIcon, LeafIcon, SealCheckIcon } from './Icons';
import { RatingReveal } from './RatingReveal';

interface RatingStudioProps {
  item: ReadingHistoryItem;
  connection: ConnectionSettings | null;
  isDemo: boolean;
  initialDraft?: CawpileDraft;
  hapticsEnabled: boolean;
  showVibeHelperByDefault: boolean;
  nextBookAfterCurrent: ReadingHistoryItem | null;
  onSaveDraft: (item: ReadingHistoryItem, variant: CawpileVariant, scores: PartialCawpileScores, currentSlot: CawpileSlot) => void;
  onCommitRating: (item: ReadingHistoryItem, request: SaveCawpileRequest) => Promise<void>;
  onClose: () => void;
  onRateNext: (next: ReadingHistoryItem) => void;
}

export const RatingStudio: React.FC<RatingStudioProps> = ({
  item,
  connection,
  isDemo,
  initialDraft,
  hapticsEnabled,
  showVibeHelperByDefault,
  nextBookAfterCurrent,
  onSaveDraft,
  onCommitRating,
  onClose,
  onRateNext,
}) => {
  const [variant, setVariant] = useState<CawpileVariant>(initialDraft?.variant ?? item.cawpile?.variant ?? 'fiction');
  const [scores, setScores] = useState<PartialCawpileScores>(
    initialDraft?.scores ?? (item.cawpile ? { ...item.cawpile.scores } : {})
  );
  const [step, setStep] = useState<CawpileSlot | 'reveal'>(initialDraft?.currentSlot ?? 'c');
  const [showGuide, setShowGuide] = useState(false);
  const [selectedBand, setSelectedBand] = useState<VibeBand | null>(null);
  const [didSave, setDidSave] = useState(false);
  const swipeStart = useRef<{ x: number; y: number } | null>(null);

  const activeSlot = step === 'reveal' ? null : step;
  const scoredCount = CAWPILE_SLOTS.filter((s) => scores[s] !== undefined).length;

  const persist = (nextVariant: CawpileVariant, nextScores: PartialCawpileScores, nextStep: CawpileSlot | 'reveal') => {
    onSaveDraft(item, nextVariant, nextScores, nextStep === 'reveal' ? 'e' : nextStep);
  };

  const handleVariantChange = (nextVariant: CawpileVariant) => {
    setVariant(nextVariant);
    persist(nextVariant, scores, step);
  };

  const jumpTo = (slot: CawpileSlot) => {
    pulseHaptic(hapticsEnabled, 8);
    const val = scores[slot];
    setSelectedBand(val !== undefined ? vibeBandFor(val) : null);
    setStep(slot);
    persist(variant, scores, slot);
  };

  const goNext = (from: CawpileSlot) => {
    const idx = CAWPILE_SLOTS.indexOf(from);
    if (idx < CAWPILE_SLOTS.length - 1) {
      jumpTo(CAWPILE_SLOTS[idx + 1]);
    } else if (isCompleteScores(scores)) {
      pulseHaptic(hapticsEnabled, 14);
      setStep('reveal');
    } else {
      const missing = CAWPILE_SLOTS.find((s) => scores[s] === undefined);
      if (missing) jumpTo(missing);
    }
  };

  const setSlotScore = (slot: CawpileSlot, value: number) => {
    const nextScores = { ...scores, [slot]: value };
    setScores(nextScores);
    setSelectedBand(vibeBandFor(value));
    persist(variant, nextScores, slot);
  };

  const onTouchStart = (e: React.TouchEvent) => {
    if ((e.target as HTMLElement).closest('.track-grid')) return;
    swipeStart.current = { x: e.touches[0].clientX, y: e.touches[0].clientY };
  };

  const onTouchEnd = (e: React.TouchEvent) => {
    if (!swipeStart.current || !activeSlot) return;
    const dx = e.changedTouches[0].clientX - swipeStart.current.x;
    const dy = e.changedTouches[0].clientY - swipeStart.current.y;
    swipeStart.current = null;
    if (Math.abs(dx) < 80 || Math.abs(dy) > 55) return;
    const idx = CAWPILE_SLOTS.indexOf(activeSlot);
    if (dx < 0 && scores[activeSlot] !== undefined) {
      goNext(activeSlot);
    } else if (dx > 0 && idx > 0) {
      jumpTo(CAWPILE_SLOTS[idx - 1]);
    }
  };

  const slot = activeSlot ?? 'c';
  const guide = getSlotGuide(slot, variant);
  const currentValue = scores[slot];
  const activeBand = currentValue !== undefined ? vibeBandFor(currentValue) : selectedBand;
  const idx = CAWPILE_SLOTS.indexOf(slot);
  const prevSlot = idx > 0 ? CAWPILE_SLOTS[idx - 1] : null;
  const nextSlot = idx < CAWPILE_SLOTS.length - 1 ? CAWPILE_SLOTS[idx + 1] : null;

  return (
    <div className="studio-overlay" role="dialog" aria-modal="true" aria-label={`Rate ${item.title || 'book'} with CAWPILE`}>
      {!didSave && (
        <header className="studio-top">
          <div className="studio-top-inner">
            <div className="studio-nav-row">
              <button
                type="button"
                className="text-btn"
                onClick={() => {
                  persist(variant, scores, step);
                  onClose();
                }}
              >
                Save &amp; Pause
              </button>
              <strong style={{ fontSize: '0.95rem' }}>CAWPILE</strong>
              <span className="tnum" style={{ fontSize: '0.82rem', fontWeight: 700, color: 'var(--secondary-ink)', minWidth: 86, textAlign: 'right' }}>
                {scoredCount} of 7
              </span>
            </div>

            <div className="studio-book-row">
              <BookCover item={item} connection={connection} width={32} height={46} radius={5} />
              <div className="studio-book-meta">
                <div className="studio-book-title">{item.title || 'Untitled Book'}</div>
                <div className="studio-book-sub">{scoredCount} of 7 stamped</div>
              </div>
              <div className="segmented" style={{ width: 152, flexShrink: 0 }}>
                <button
                  type="button"
                  className={`seg-btn ${variant === 'fiction' ? 'active' : ''}`}
                  style={{ minHeight: 32, fontSize: '0.72rem', padding: '0 6px' }}
                  onClick={() => handleVariantChange('fiction')}
                >
                  Fiction
                </button>
                <button
                  type="button"
                  className={`seg-btn ${variant === 'nonfiction' ? 'active' : ''}`}
                  style={{ minHeight: 32, fontSize: '0.72rem', padding: '0 6px' }}
                  onClick={() => handleVariantChange('nonfiction')}
                >
                  Non-fiction
                </button>
              </div>
            </div>

            <CawpileRail
              scores={scores}
              variant={variant}
              activeSlot={activeSlot}
              isRevealActive={step === 'reveal'}
              onSelectSlot={jumpTo}
              onSelectReveal={() => {
                if (isCompleteScores(scores)) setStep('reveal');
              }}
            />
          </div>
        </header>
      )}

      {step === 'reveal' ? (
        <div className="studio-scroll">
          <div className="studio-body">
            <RatingReveal
              item={item}
              variant={variant}
              scores={scores}
              isDemo={isDemo}
              didSave={didSave}
              nextBookAfterCurrent={nextBookAfterCurrent}
              onEditSlot={jumpTo}
              onSave={async (req) => {
                await onCommitRating(item, req);
                pulseHaptic(hapticsEnabled, 25);
                setDidSave(true);
              }}
              onDone={onClose}
              onRateNext={onRateNext}
            />
          </div>
        </div>
      ) : (
        <>
          <div className="studio-scroll" onTouchStart={onTouchStart} onTouchEnd={onTouchEnd}>
            <div className="studio-body">
              <div className="cat-header">
                <div className="cat-stamp">{slot.toUpperCase()}</div>
                <div>
                  <h2 className="cat-title">{guide.name}</h2>
                  <p className="cat-prompt">{guide.shortPrompt}</p>
                </div>
              </div>

              <div className="zine-card" style={{ padding: '6px 14px' }}>
                <button type="button" className="guide-toggle" onClick={() => setShowGuide((v) => !v)}>
                  <span style={{ display: 'inline-flex', alignItems: 'center', gap: 8 }}>
                    <HelpCircleIcon size={18} />
                    {showGuide ? 'Hide guide & questions' : 'What does this mean? Examples & tips'}
                  </span>
                  <ChevronIcon direction={showGuide ? 'up' : 'down'} />
                </button>
                {showGuide && (
                  <div className="guide-body">
                    <p style={{ margin: 0 }}>{guide.plainExplanation}</p>
                    <div className="guide-tip">
                      <span style={{ color: 'var(--teal)', display: 'inline-flex', marginTop: 2 }}>
                        <LeafIcon size={15} />
                      </span>
                      <span>{guide.notToOverthink}</span>
                    </div>
                    <ul className="guide-questions">
                      {guide.reflectionQuestions.map((q) => (
                        <li key={q}>{q}</li>
                      ))}
                    </ul>
                  </div>
                )}
              </div>

              {showVibeHelperByDefault && (
                <div>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 8 }}>
                    <strong style={{ fontSize: '0.9rem' }}>Narrow it down first</strong>
                    <span style={{ fontSize: '0.78rem', color: 'var(--secondary-ink)' }}>Optional</span>
                  </div>
                  <div className="vibe-grid">
                    {VIBE_BANDS.map((band) => {
                      const copy = guide.vibeLabels[band.id];
                      const selected = activeBand === band.id;
                      return (
                        <button
                          key={band.id}
                          type="button"
                          className={`vibe-card ${band.id} ${selected ? 'selected' : ''}`}
                          onClick={() => {
                            pulseHaptic(hapticsEnabled, 12);
                            setSelectedBand(band.id);
                            if (currentValue === undefined || vibeBandFor(currentValue) !== band.id) {
                              setSlotScore(slot, band.defaultScore);
                            }
                          }}
                        >
                          <span className="band-num">{band.label}</span>
                          <span className="band-title">{copy.title}</span>
                        </button>
                      );
                    })}
                  </div>
                </div>
              )}

              <div className="zine-card" style={{ padding: 16 }}>
                <div className="score-readout-row">
                  {currentValue !== undefined ? (
                    <div style={{ display: 'flex', alignItems: 'baseline', gap: 5 }}>
                      <span
                        className="score-big"
                        style={{
                          color:
                            vibeBandFor(currentValue) === 'low'
                              ? 'var(--coral)'
                              : vibeBandFor(currentValue) === 'mid'
                                ? 'var(--cobalt)'
                                : 'var(--teal)',
                        }}
                      >
                        {currentValue}
                      </span>
                      <span className="tnum" style={{ fontWeight: 700, color: 'var(--secondary-ink)' }}>
                        / 10
                      </span>
                    </div>
                  ) : (
                    <strong style={{ fontSize: '1.05rem', color: 'var(--cobalt)' }}>Slide or tap a number</strong>
                  )}
                  {currentValue !== undefined && (
                    <span className="meta-chip">{bandRangeLabel(vibeBandFor(currentValue))} band</span>
                  )}
                </div>

                <p
                  className="score-anchor"
                  style={{ color: currentValue !== undefined ? 'var(--ink)' : 'var(--secondary-ink)' }}
                >
                  {currentValue !== undefined
                    ? guide.scoreAnchors[currentValue]
                    : 'Slide or tap a number from 1 to 10 below to see what each score feels like.'}
                </p>

                <GesturalScoreTrack
                  value={currentValue}
                  highlightedBand={activeBand}
                  hapticsEnabled={hapticsEnabled}
                  slotName={guide.name}
                  onSelect={(val) => setSlotScore(slot, val)}
                />
              </div>
            </div>
          </div>

          <footer className="studio-footer">
            <div className="studio-footer-inner">
              <button
                type="button"
                className="btn-secondary"
                disabled={!prevSlot}
                onClick={() => prevSlot && jumpTo(prevSlot)}
              >
                <ArrowLeftIcon size={16} />
                Back
              </button>
              <button
                type="button"
                className="btn-primary"
                disabled={currentValue === undefined}
                onClick={() => goNext(slot)}
              >
                {currentValue === undefined
                  ? 'Pick a score to continue'
                  : nextSlot
                    ? `Next: ${getSlotName(nextSlot, variant)}`
                    : isCompleteScores(scores)
                      ? 'See Final Rating'
                      : 'Finish remaining letters'}
                {currentValue !== undefined && (nextSlot ? <ArrowRightIcon size={16} /> : <SealCheckIcon size={18} />)}
              </button>
            </div>
          </footer>
        </>
      )}
    </div>
  );
};
