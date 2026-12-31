export const CAWPILE_SLOTS = ['c', 'a', 'w', 'p', 'i', 'l', 'e'] as const;
export type CawpileSlot = (typeof CAWPILE_SLOTS)[number];

export const CAWPILE_VARIANTS = ['fiction', 'nonfiction'] as const;
export type CawpileVariant = (typeof CAWPILE_VARIANTS)[number];

export type CawpileScores = Record<CawpileSlot, number>;
export type PartialCawpileScores = Partial<Record<CawpileSlot, number>>;

export interface CawpileRating {
  variant: CawpileVariant;
  scores: CawpileScores;
  score: number;
}

export interface SaveCawpileRequest {
  variant: CawpileVariant;
  scores: CawpileScores;
}

export type VibeBand = 'low' | 'mid' | 'high';

export const VIBE_BANDS: { id: VibeBand; label: string; range: [number, number]; defaultScore: number }[] = [
  { id: 'low', label: '1–4', range: [1, 4], defaultScore: 3 },
  { id: 'mid', label: '5–7', range: [5, 7], defaultScore: 6 },
  { id: 'high', label: '8–10', range: [8, 10], defaultScore: 9 },
];

export function vibeBandFor(value: number): VibeBand {
  if (value <= 4) return 'low';
  if (value <= 7) return 'mid';
  return 'high';
}

export function bandRangeLabel(band: VibeBand): string {
  return VIBE_BANDS.find((entry) => entry.id === band)?.label ?? '';
}

export function isCompleteScores(scores: PartialCawpileScores): scores is CawpileScores {
  return CAWPILE_SLOTS.every((slot) => {
    const val = scores[slot];
    return typeof val === 'number' && Number.isInteger(val) && val >= 1 && val <= 10;
  });
}

/** Exact BookOrbit formula: mean of seven whole scores rounded to one decimal. */
export function cawpileScore(scores: CawpileScores): number {
  let sum = 0;
  for (const slot of CAWPILE_SLOTS) sum += scores[slot];
  return Math.round((sum * 10) / CAWPILE_SLOTS.length) / 10;
}

/** Exact BookOrbit formula: round score to whole number, then halve into 0.5–5.0 stars. */
export function cawpileStars(score: number): number {
  const tenths = Math.min(Math.max(Math.round(score * 10), 10), 100);
  return Math.floor((tenths + 5) / 10) / 2;
}

export function formatCawpileScore(score: number): string {
  return score === 10 ? '10' : score.toFixed(1);
}

export function formatStars(stars: number): string {
  return Number.isInteger(stars) ? String(stars) : stars.toFixed(1);
}
