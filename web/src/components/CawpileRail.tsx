import React from 'react';
import { CAWPILE_SLOTS, type CawpileSlot, type CawpileVariant, type PartialCawpileScores } from '../lib/cawpile';
import { getSlotName } from '../lib/cawpileGuide';
import { SealCheckIcon } from './Icons';

export const MiniCawpileStrip: React.FC<{
  scores: PartialCawpileScores;
  activeSlot?: CawpileSlot | null;
  tight?: boolean;
}> = ({ scores, activeSlot = null, tight = false }) => (
  <div className={`mini-strip ${tight ? 'tight' : ''}`} aria-hidden="true">
    {CAWPILE_SLOTS.map((slot) => {
      const value = scores[slot];
      const isActive = activeSlot === slot;
      const cls = isActive ? 'active' : value !== undefined ? 'scored' : '';
      return (
        <div key={slot} className={`mini-tile ${cls}`}>
          {value !== undefined ? `${slot.toUpperCase()}${value}` : slot.toUpperCase()}
        </div>
      );
    })}
  </div>
);

export const CawpileRail: React.FC<{
  scores: PartialCawpileScores;
  variant: CawpileVariant;
  activeSlot: CawpileSlot | null;
  isRevealActive: boolean;
  onSelectSlot: (slot: CawpileSlot) => void;
  onSelectReveal: () => void;
}> = ({ scores, variant, activeSlot, isRevealActive, onSelectSlot, onSelectReveal }) => {
  const ready = CAWPILE_SLOTS.every((slot) => scores[slot] !== undefined);
  return (
    <div className="letter-rail" role="tablist" aria-label="CAWPILE steps">
      {CAWPILE_SLOTS.map((slot) => {
        const value = scores[slot];
        const isActive = !isRevealActive && activeSlot === slot;
        const name = getSlotName(slot, variant);
        const cls = isActive ? 'active' : value !== undefined ? 'scored' : '';
        return (
          <button
            key={slot}
            type="button"
            role="tab"
            aria-selected={isActive}
            aria-label={value !== undefined ? `${name}, scored ${value} out of 10` : `${name}, not scored yet`}
            className={`rail-tile ${cls}`}
            onClick={() => onSelectSlot(slot)}
          >
            <span className="rail-letter">{slot.toUpperCase()}</span>
            <span className="rail-val">{value !== undefined ? value : '–'}</span>
          </button>
        );
      })}
      <button
        type="button"
        role="tab"
        aria-selected={isRevealActive}
        aria-label={ready ? 'Review final CAWPILE score' : 'Score all seven letters to reveal final rating'}
        className={`rail-tile reveal ${ready ? 'ready' : ''} ${isRevealActive ? 'active' : ''}`}
        disabled={!ready}
        onClick={onSelectReveal}
      >
        <SealCheckIcon size={14} />
        <span className="rail-val">{ready ? 'End' : 'Sum'}</span>
      </button>
    </div>
  );
};
