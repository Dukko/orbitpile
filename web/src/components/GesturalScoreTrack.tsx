import React, { useRef } from 'react';
import { vibeBandFor, type VibeBand } from '../lib/cawpile';
import { pulseHaptic } from '../lib/storage';

interface GesturalScoreTrackProps {
  value: number | undefined;
  highlightedBand: VibeBand | null;
  hapticsEnabled: boolean;
  slotName: string;
  onSelect: (value: number) => void;
}

const NUMBERS = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];

export const GesturalScoreTrack: React.FC<GesturalScoreTrackProps> = ({
  value,
  highlightedBand,
  hapticsEnabled,
  slotName,
  onSelect,
}) => {
  const trackRef = useRef<HTMLDivElement | null>(null);
  const draggingRef = useRef(false);
  const lastValueRef = useRef<number | null>(null);

  const pickFromClientX = (clientX: number) => {
    const el = trackRef.current;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    const frac = Math.min(Math.max((clientX - rect.left) / Math.max(1, rect.width), 0), 0.9999);
    const next = Math.floor(frac * 10) + 1;
    if (next !== lastValueRef.current) {
      lastValueRef.current = next;
      pulseHaptic(hapticsEnabled, 10);
      onSelect(next);
    }
  };

  const onPointerDown = (e: React.PointerEvent<HTMLDivElement>) => {
    draggingRef.current = true;
    lastValueRef.current = null;
    e.currentTarget.setPointerCapture(e.pointerId);
    pickFromClientX(e.clientX);
  };

  const onPointerMove = (e: React.PointerEvent<HTMLDivElement>) => {
    if (!draggingRef.current) return;
    pickFromClientX(e.clientX);
  };

  const onPointerUp = (e: React.PointerEvent<HTMLDivElement>) => {
    draggingRef.current = false;
    lastValueRef.current = null;
    if (e.currentTarget.hasPointerCapture(e.pointerId)) {
      e.currentTarget.releasePointerCapture(e.pointerId);
    }
  };

  const onKeyDown = (e: React.KeyboardEvent<HTMLDivElement>) => {
    if (e.key === 'ArrowRight' || e.key === 'ArrowUp') {
      e.preventDefault();
      const next = Math.min(10, (value ?? 5) + 1);
      pulseHaptic(hapticsEnabled, 10);
      onSelect(next);
    } else if (e.key === 'ArrowLeft' || e.key === 'ArrowDown') {
      e.preventDefault();
      const prev = Math.max(1, (value ?? 6) - 1);
      pulseHaptic(hapticsEnabled, 10);
      onSelect(prev);
    }
  };

  return (
    <div>
      <div
        ref={trackRef}
        className="track-grid"
        role="slider"
        tabIndex={0}
        aria-label={`${slotName} score`}
        aria-valuemin={1}
        aria-valuemax={10}
        aria-valuenow={value}
        aria-valuetext={value ? `${value} out of 10` : 'Not scored yet'}
        onPointerDown={onPointerDown}
        onPointerMove={onPointerMove}
        onPointerUp={onPointerUp}
        onPointerCancel={onPointerUp}
        onKeyDown={onKeyDown}
      >
        {NUMBERS.map((num) => {
          const isSelected = value === num;
          const isFilled = value !== undefined && num <= value;
          const numBand = vibeBandFor(num);
          const inBand = highlightedBand === numBand;
          const classes = [
            'track-cell',
            isSelected ? `selected band-${numBand}` : isFilled ? 'filled' : inBand ? `in-${numBand}` : '',
          ]
            .filter(Boolean)
            .join(' ');
          return (
            <div key={num} className={classes} aria-hidden="true">
              {num}
            </div>
          );
        })}
      </div>
      <div className="track-legend">
        <span style={{ color: highlightedBand === 'low' ? 'var(--coral)' : undefined }}>1–4 Low</span>
        <span style={{ color: highlightedBand === 'mid' ? 'var(--cobalt)' : undefined }}>5–7 Middle</span>
        <span style={{ color: highlightedBand === 'high' ? 'var(--teal)' : undefined }}>8–10 High</span>
      </div>
    </div>
  );
};
