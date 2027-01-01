import React, { useEffect, useRef, useState } from 'react';
import {
  bandRangeLabel,
  CAWPILE_SLOTS,
  isCompleteScores,
  VIBE_BANDS,
  vibeBandFor,
  type CawpileSlot,
  type PartialCawpileScores,
  type VibeBand,
} from '../lib/cawpile';
import type { ConnectionSettings } from '../lib/api';
import { getModuleGuide, type MediaItem, type ModuleDefinition, type ModuleDraft } from '../lib/modules';
import { pulseHaptic } from '../lib/storage';
import { BookCover } from './BookCover';
import { GesturalScoreTrack } from './GesturalScoreTrack';
import { ArrowLeftIcon, ArrowRightIcon, ChevronIcon, HelpCircleIcon, LeafIcon, SealCheckIcon } from './Icons';
import { RatingReveal } from './RatingReveal';

interface RatingStudioProps {
  item: MediaItem;
  moduleDef: ModuleDefinition;
  connection: ConnectionSettings | null;
  saveLabel: string;
  destinationLabel: string;
  initialDraft?: ModuleDraft;
  hapticsEnabled: boolean;
  showVibeHelperByDefault: boolean;
  nextItemAfterCurrent: MediaItem | null;
  onSaveDraft: (item: MediaItem, variantId: string, scores: PartialCawpileScores, currentSlot: CawpileSlot) => void;
  onCommitRating: (item: MediaItem, variantId: string, scores: Record<CawpileSlot, number>) => Promise<void>;
  onClose: () => void;
  onRateNext: (next: MediaItem) => void;
}

export const RatingStudio: React.FC<RatingStudioProps> = ({
  item,
  moduleDef,
  connection,
  saveLabel,
  destinationLabel,
  initialDraft,
  hapticsEnabled,
  showVibeHelperByDefault,
  nextItemAfterCurrent,
  onSaveDraft,
  onCommitRating,
  onClose,
  onRateNext,
}) => {
  const [variantId, setVariantId] = useState<string>(
    initialDraft?.variantId ?? item.rating?.variantId ?? moduleDef.defaultVariantId
  );
  const [scores, setScores] = useState<PartialCawpileScores>(
    initialDraft?.scores ?? (item.rating ? { ...item.rating.scores } : {})
  );
  const [step, setStep] = useState<CawpileSlot | 'reveal'>(initialDraft?.currentSlot ?? 'c');
  const [showGuide, setShowGuide] = useState(false);
  const [selectedBand, setSelectedBand] = useState<VibeBand | null>(null);
  const [didSave, setDidSave] = useState(false);
  const swipeStart = useRef<{ x: number; y: number } | null>(null);

  const activeSlot = step === 'reveal' ? null : step;
  const scoredCount = CAWPILE_SLOTS.filter((s) => scores[s] !== undefined).length;

  const persist = (nextVariant: string, nextScores: PartialCawpileScores, nextStep: CawpileSlot | 'reveal') => {
    onSaveDraft(item, nextVariant, nextScores, nextStep === 'reveal' ? 'e' : nextStep);
  };

  const handleVariantChange = (nextVariant: string) => {
    setVariantId(nextVariant);
    persist(nextVariant, scores, step);
  };

  const jumpTo = (slot: CawpileSlot) => {
    pulseHaptic(hapticsEnabled, 8);
    const val = scores[slot];
    setSelectedBand(val !== undefined ? vibeBandFor(val) : null);
    setStep(slot);
    persist(variantId, scores, slot);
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
    persist(variantId, nextScores, slot);
  };

  const keydownHandlerRef = useRef<(e: KeyboardEvent) => void>(() => {});
  keydownHandlerRef.current = (e: KeyboardEvent) => {
    if (didSave || step === 'reveal') return;
    if (e.target instanceof HTMLInputElement || e.target instanceof HTMLTextAreaElement) return;
    if (e.metaKey || e.ctrlKey || e.altKey) return;
    if (/^[0-9]$/.test(e.key)) {
      const val = e.key === '0' ? 10 : Number(e.key);
      setSlotScore(step, val);
      return;
    }
    const idx = CAWPILE_SLOTS.indexOf(step);
    if (e.key === 'ArrowLeft' && idx > 0) {
      jumpTo(CAWPILE_SLOTS[idx - 1]);
    } else if ((e.key === 'ArrowRight' || e.key === 'Enter') && scores[step] !== undefined) {
      goNext(step);
    }
  };

  useEffect(() => {
    const listener = (e: KeyboardEvent) => keydownHandlerRef.current(e);
    window.addEventListener('keydown', listener);
    return () => window.removeEventListener('keydown', listener);
  }, []);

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
  const guide = getModuleGuide(moduleDef, variantId, slot);
  const currentValue = scores[slot];
  const activeBand = currentValue !== undefined ? vibeBandFor(currentValue) : selectedBand;
  const idx = CAWPILE_SLOTS.indexOf(slot);
  const prevSlot = idx > 0 ? CAWPILE_SLOTS[idx - 1] : null;
  const nextSlot = idx < CAWPILE_SLOTS.length - 1 ? CAWPILE_SLOTS[idx + 1] : null;
  const revealReady = isCompleteScores(scores);

  return (
    <div className="studio-overlay" role="dialog" aria-modal="true" aria-label={`Rate ${item.title} with CAWPILE`}>
      {!didSave && (
        <header className="studio-top">
          <div className="studio-top-inner studio-wide">
            <div className="studio-nav-row">
              <button
                type="button"
                className="text-btn"
                onClick={() => {
                  persist(variantId, scores, step);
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
                <div className="studio-book-title">{item.title}</div>
                <div className="studio-book-sub">{scoredCount} of 7 stamped</div>
              </div>
              <div className="segmented" style={{ width: 162, flexShrink: 0 }}>
                {moduleDef.variants.map((variant) => (
                  <button
                    key={variant.id}
                    type="button"
                    className={`seg-btn ${variantId === variant.id ? 'active' : ''}`}
                    style={{ minHeight: 32, fontSize: '0.72rem', padding: '0 6px' }}
                    onClick={() => handleVariantChange(variant.id)}
                  >
                    {variant.shortName}
                  </button>
                ))}
              </div>
            </div>

            <div className="letter-rail" role="tablist" aria-label="CAWPILE categories">
              {CAWPILE_SLOTS.map((s) => {
                const val = scores[s];
                const isActive = activeSlot === s && step !== 'reveal';
                const g = getModuleGuide(moduleDef, variantId, s);
                return (
                  <button
                    key={s}
                    type="button"
                    role="tab"
                    aria-selected={isActive}
                    aria-label={`${g.name}, ${val !== undefined ? `scored ${val} out of 10` : 'not scored yet'}`}
                    className={`rail-tile ${isActive ? 'active' : val !== undefined ? 'scored' : ''}`}
                    onClick={() => jumpTo(s)}
                  >
                    <span className="rail-letter">{s.toUpperCase()}</span>
                    <span className="rail-val">{val !== undefined ? val : '-'}</span>
                  </button>
                );
              })}
              <button
                type="button"
                className={`rail-tile reveal ${step === 'reveal' ? 'active' : revealReady ? 'ready' : ''}`}
                disabled={!revealReady}
                aria-label={revealReady ? 'Review final CAWPILE score' : 'Score all seven letters to reveal final rating'}
                onClick={() => {
                  if (revealReady) setStep('reveal');
                }}
              >
                <SealCheckIcon size={14} />
                <span className="rail-val">{revealReady ? 'End' : 'Sum'}</span>
              </button>
            </div>
          </div>
        </header>
      )}

      {step === 'reveal' ? (
        <div className="studio-scroll">
          <div className="studio-body studio-wide">
            <RatingReveal
              item={item}
              moduleDef={moduleDef}
              variantId={variantId}
              scores={scores}
              saveLabel={saveLabel}
              destinationLabel={destinationLabel}
              didSave={didSave}
              nextItemAfterCurrent={nextItemAfterCurrent}
              onEditSlot={jumpTo}
              onSave={async (vId, completeScores) => {
                await onCommitRating(item, vId, completeScores);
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
            <div className="studio-body studio-wide studio-two-col">
              <div className="studio-col">
                <div className="cat-header">
                  <div className="cat-stamp">{slot.toUpperCase()}</div>
                  <div>
                    <h2 className="cat-title">{guide.name}</h2>
                    <p className="cat-prompt">{guide.shortPrompt}</p>
                  </div>
                </div>

                <div className="zine-card guide-card" style={{ padding: '6px 14px' }}>
                  <button type="button" className="guide-toggle" onClick={() => setShowGuide((v) => !v)}>
                    <span style={{ display: 'inline-flex', alignItems: 'center', gap: 8 }}>
                      <HelpCircleIcon size={18} />
                      {showGuide ? 'Hide guide & questions' : 'What does this mean? Examples & tips'}
                    </span>
                    <ChevronIcon direction={showGuide ? 'up' : 'down'} />
                  </button>
                  <div className={`guide-body ${showGuide ? 'open' : ''}`}>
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
                </div>
              </div>

              <div className="studio-col">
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
                <p className="kbd-hint">Keyboard: press 1-9 (0 for 10), arrow keys to move.</p>
              </div>
            </div>
          </div>

          <footer className="studio-footer">
            <div className="studio-footer-inner studio-wide">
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
                    ? `Next: ${getModuleGuide(moduleDef, variantId, nextSlot).name}`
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
