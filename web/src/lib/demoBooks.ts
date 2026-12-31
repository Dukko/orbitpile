import { cawpileScore, cawpileStars, type CawpileRating, type CawpileScores, type CawpileSlot, type CawpileVariant } from './cawpile';

export interface DemoCoverStyle {
  baseHex: string;
  accentHex: string;
  inkHex: string;
  badgeText: string;
}

export interface ReadingHistoryItem {
  id: number;
  bookId: number | null;
  title: string | null;
  authors: string[];
  seriesName?: string | null;
  seriesIndex?: string | null;
  format?: string | null;
  pageCount?: number | null;
  coverVersion?: string | null;
  startedOn?: string | null;
  endedOn?: string | null;
  outcome: string;
  rating: number | null;
  ratingExact?: number | null;
  cawpile?: CawpileRating | null;
  demoCoverStyle?: DemoCoverStyle;
}

export interface CawpileDraft {
  attemptId: number;
  bookId: number | null;
  bookTitle: string;
  variant: CawpileVariant;
  scores: Partial<Record<CawpileSlot, number>>;
  currentSlot: CawpileSlot;
  updatedAt: string;
}

export function effectiveStars(item: ReadingHistoryItem): number | null {
  return item.ratingExact ?? item.rating ?? null;
}

export function isUnrated(item: ReadingHistoryItem): boolean {
  return !item.cawpile && effectiveStars(item) === null;
}

export function isStarsOnly(item: ReadingHistoryItem): boolean {
  return !item.cawpile && effectiveStars(item) !== null;
}

export function formatFinishedDate(endedOn?: string | null): string | null {
  if (!endedOn) return null;
  const iso = endedOn.slice(0, 10);
  const parsed = new Date(`${iso}T12:00:00`);
  if (Number.isNaN(parsed.getTime())) return endedOn;
  return parsed.toLocaleDateString(undefined, { month: 'short', day: 'numeric' });
}

function makeRated(
  id: number,
  title: string,
  authors: string[],
  format: string,
  pageCount: number,
  endedOn: string,
  variant: CawpileVariant,
  scores: CawpileScores,
  demoCoverStyle: DemoCoverStyle
): ReadingHistoryItem {
  const score = cawpileScore(scores);
  const stars = cawpileStars(score);
  return {
    id,
    bookId: id,
    title,
    authors,
    format,
    pageCount,
    endedOn,
    outcome: 'completed',
    rating: Math.round(stars),
    ratingExact: Number.isInteger(stars) ? null : stars,
    cawpile: { variant, scores, score },
    demoCoverStyle,
  };
}

export function createDemoBooks(): ReadingHistoryItem[] {
  return [
    {
      id: 901,
      bookId: 901,
      title: 'The Glass Observatory',
      authors: ['Maren Halvorsen'],
      seriesName: 'Northlight',
      seriesIndex: '1',
      format: 'epub',
      pageCount: 364,
      startedOn: '2026-12-18',
      endedOn: '2026-12-28',
      outcome: 'completed',
      rating: null,
      cawpile: null,
      demoCoverStyle: { baseHex: '#1F4E8C', accentHex: '#F4C26B', inkHex: '#F6F1E7', badgeText: 'Fiction' },
    },
    {
      id: 902,
      bookId: 902,
      title: 'Salt & Lanterns',
      authors: ['Kofi Mensah'],
      format: 'epub',
      pageCount: 298,
      startedOn: '2026-12-14',
      endedOn: '2026-12-24',
      outcome: 'completed',
      rating: null,
      cawpile: null,
      demoCoverStyle: { baseHex: '#D14C3B', accentHex: '#F7E6C4', inkHex: '#FFFDF8', badgeText: 'Mystery' },
    },
    {
      id: 903,
      bookId: 903,
      title: 'How Forests Remember',
      authors: ['Dr. S. Takahashi'],
      format: 'audiobook',
      pageCount: 320,
      startedOn: '2026-12-08',
      endedOn: '2026-12-19',
      outcome: 'completed',
      rating: null,
      cawpile: null,
      demoCoverStyle: { baseHex: '#28665A', accentHex: '#E9D9A9', inkHex: '#F7F5EE', badgeText: 'Non-fiction' },
    },
    {
      id: 904,
      bookId: 904,
      title: 'Paper Orbit',
      authors: ['Camila Duarte'],
      format: 'epub',
      pageCount: 256,
      startedOn: '2026-12-04',
      endedOn: '2026-12-14',
      outcome: 'completed',
      rating: null,
      cawpile: null,
      demoCoverStyle: { baseHex: '#2E3557', accentHex: '#F2A68D', inkHex: '#F7F3EB', badgeText: 'Sci-fi' },
    },
    {
      id: 905,
      bookId: 905,
      title: 'Station Nine, Quietly',
      authors: ['Tessa Gallagher'],
      format: 'epub',
      pageCount: 284,
      startedOn: '2026-12-01',
      endedOn: '2026-12-11',
      outcome: 'completed',
      rating: 4,
      ratingExact: null,
      cawpile: null,
      demoCoverStyle: { baseHex: '#31587A', accentHex: '#CBE0F5', inkHex: '#F7F9FC', badgeText: 'Stars only' },
    },
    makeRated(
      906,
      'Bramble & Clockwork',
      ['Owen Pritchard'],
      'epub',
      412,
      '2026-11-29',
      'fiction',
      { c: 9, a: 9, w: 8, p: 8, i: 9, l: 8, e: 10 },
      { baseHex: '#B56A2B', accentHex: '#F6E5B8', inkHex: '#FFFDF8', badgeText: 'Fantasy' }
    ),
    makeRated(
      907,
      'Small Rooms, Loud Minds',
      ['Hannah Lindholm'],
      'audiobook',
      272,
      '2026-11-18',
      'nonfiction',
      { c: 8, a: 9, w: 9, p: 9, i: 8, l: 8, e: 9 },
      { baseHex: '#1E446E', accentHex: '#E8C5B8', inkHex: '#F8F4EC', badgeText: 'Essays' }
    ),
    makeRated(
      908,
      'A Map of Wet Pavements',
      ['Nadia Benali'],
      'epub',
      238,
      '2026-11-05',
      'fiction',
      { c: 7, a: 8, w: 7, p: 6, i: 7, l: 7, e: 7 },
      { baseHex: '#4D5061', accentHex: '#E4D7C5', inkHex: '#F7F4EE', badgeText: 'Fiction' }
    ),
  ];
}

export function createSeedDraft(): CawpileDraft {
  return {
    attemptId: 901,
    bookId: 901,
    bookTitle: 'The Glass Observatory',
    variant: 'fiction',
    scores: { c: 9, a: 8, w: 9 },
    currentSlot: 'p',
    updatedAt: new Date().toISOString(),
  };
}
