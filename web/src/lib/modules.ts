import type { CawpileRating, CawpileSlot, CawpileVariant, PartialCawpileScores } from './cawpile';
import { getSlotGuide, type SlotGuide } from './cawpileGuide';
import { createDemoBooks, createSeedDraft, effectiveStars, type CawpileDraft, type ReadingHistoryItem } from './demoBooks';

export type RatingModuleId = 'books' | 'movies' | 'games';

export interface ModuleRating {
  moduleId: RatingModuleId;
  variantId: string;
  scores: Record<CawpileSlot, number>;
  score: number;
  stars: number;
  ratedAt: string;
}

export interface MediaItem {
  id: string;
  moduleId: RatingModuleId;
  title: string;
  subtitle: string;
  metadataChips: string[];
  completedOn: string | null;
  mediaKind: 'book' | 'audiobook' | 'movie' | 'game';
  existingStars: number | null;
  rating: ModuleRating | null;
  refractId?: string | null;
  coverImageURL?: string | null;
  demoCoverStyle?: {
    spineHex?: string;
    baseHex: string;
    accentHex: string;
    inkHex: string;
    badgeText: string;
  };
  bookOrbitItem?: ReadingHistoryItem;
}

export interface ModuleDraft {
  key: string;
  moduleId: RatingModuleId;
  itemId: string;
  itemTitle: string;
  variantId: string;
  scores: PartialCawpileScores;
  currentSlot: CawpileSlot;
  updatedAt: string;
}

export interface ModuleVariantDefinition {
  id: string;
  displayName: string;
  shortName: string;
  guides: Record<CawpileSlot, SlotGuide>;
}

export interface ModuleDefinition {
  id: RatingModuleId;
  displayName: string;
  shortName: string;
  systemName: 'CAWPILE';
  tagline: string;
  itemNounSingular: string;
  itemNounPlural: string;
  creatorLabel: string;
  enabledByDefault: boolean;
  supportsManualAdd: boolean;
  plannedServices: string[];
  defaultVariantId: string;
  variants: ModuleVariantDefinition[];
  sampleItems: () => MediaItem[];
  initialSeedDraft: () => ModuleDraft | null;
}

export const MODULE_SLOTS: CawpileSlot[] = ['c', 'a', 'w', 'p', 'i', 'l', 'e'];

export function draftKey(moduleId: RatingModuleId, itemId: string): string {
  return `${moduleId}::${itemId}`;
}

export function breakdownKey(moduleId: RatingModuleId, refractId: string): string {
  return `${moduleId}::${refractId}`;
}

export function refractValueForStars(stars: number): number {
  return Math.min(10, Math.max(1, Math.round(stars * 2)));
}

export function starsFromRefractValue(value: number): number {
  return Math.min(10, Math.max(1, Math.round(value))) / 2;
}

export function mediaItemFromBook(book: ReadingHistoryItem): MediaItem {
  const chips: string[] = [];
  if (book.pageCount && book.pageCount > 0) chips.push(`${book.pageCount} pp`);
  else if (book.format === 'audiobook') chips.push('Audio');

  const stars = effectiveStars(book);
  const rating: ModuleRating | null = book.cawpile
    ? {
        moduleId: 'books',
        variantId: book.cawpile.variant,
        scores: { ...book.cawpile.scores },
        score: book.cawpile.score,
        stars: stars ?? Math.round(book.cawpile.score) / 2,
        ratedAt: new Date().toISOString(),
      }
    : null;

  return {
    id: `book-${book.id}`,
    moduleId: 'books',
    title: book.title || 'Untitled Book',
    subtitle: book.authors.join(', ') || 'Unknown Author',
    metadataChips: chips,
    completedOn: book.endedOn ?? null,
    mediaKind: book.format === 'audiobook' ? 'audiobook' : 'book',
    existingStars: stars,
    rating,
    demoCoverStyle: book.demoCoverStyle,
    bookOrbitItem: book,
  };
}

export function moduleDraftFromBookDraft(draft: CawpileDraft): ModuleDraft {
  const itemId = `book-${draft.attemptId}`;
  return {
    key: draftKey('books', itemId),
    moduleId: 'books',
    itemId,
    itemTitle: draft.bookTitle,
    variantId: draft.variant,
    scores: { ...draft.scores },
    currentSlot: draft.currentSlot,
    updatedAt: draft.updatedAt,
  };
}

export function toCawpileRating(rating: ModuleRating): CawpileRating {
  return {
    variant: rating.variantId === 'nonfiction' ? 'nonfiction' : 'fiction',
    scores: { ...rating.scores },
    score: rating.score,
  };
}

function makeBookGuides(variant: CawpileVariant): Record<CawpileSlot, SlotGuide> {
  return {
    c: getSlotGuide('c', variant),
    a: getSlotGuide('a', variant),
    w: getSlotGuide('w', variant),
    p: getSlotGuide('p', variant),
    i: getSlotGuide('i', variant),
    l: getSlotGuide('l', variant),
    e: getSlotGuide('e', variant),
  };
}

function makeGuide(
  slot: CawpileSlot,
  name: string,
  shortPrompt: string,
  plainExplanation: string,
  notToOverthink: string,
  reflectionQuestions: [string, string, string],
  vibeLabels: SlotGuide['vibeLabels'],
  scoreAnchors: Record<number, string>,
  variant: CawpileVariant = 'fiction'
): SlotGuide {
  return {
    slot,
    variant,
    name,
    shortPrompt,
    plainExplanation,
    notToOverthink,
    reflectionQuestions,
    vibeLabels,
    scoreAnchors,
  };
}

const MOVIE_NARRATIVE_GUIDES: Record<CawpileSlot, SlotGuide> = {
  c: makeGuide(
    'c',
    'Characters',
    'Did the cast feel real and worth watching?',
    'Think about performances, chemistry, and how clearly each character came across on screen. Quiet performances count just as much as big dramatic ones.',
    'A villain you love to hate still counts as strong character work.',
    [
      'Did the main cast feel like real people rather than movie types?',
      'Did any scene land purely because of a look or line delivery?',
      'Did their choices make sense for who they were?',
    ],
    {
      low: { title: 'Stiff or thin', subtitle: 'Hard to believe or connect with' },
      mid: { title: 'Solid cast', subtitle: 'Mostly worked with weak spots' },
      high: { title: 'Standout acting', subtitle: 'Memorable, lived-in people' },
    },
    {
      1: 'Performances felt flat or pulled me out of every scene.',
      2: 'Characters felt like plot props with very little personality.',
      3: 'Awkward delivery or chemistry that never clicked.',
      4: 'A couple of decent beats, mostly unconvincing.',
      5: 'Passable cast. Nobody ruined a scene, nobody amazed me.',
      6: 'One or two strong performances carried thinner roles.',
      7: 'Believable cast I was happy to follow.',
      8: 'Distinct, memorable characters with strong chemistry.',
      9: 'Rich performances that made simple scenes hit hard.',
      10: 'Favorite cast in a long time. Every scene felt alive.',
    }
  ),
  a: makeGuide(
    'a',
    'Atmosphere',
    'Did the look, sound, and mood pull you in?',
    'Atmosphere covers cinematography, production design, lighting, score, and sound. Together, did they build a clear world and mood?',
    'A single-room drama can score a 10 here if the mood and sound feel deliberate.',
    [
      'When you picture the film, does a specific shot, color, or sound come to mind?',
      'Did the tone stay steady across the whole runtime?',
      'Did it make you forget about the room you were watching in?',
    ],
    {
      low: { title: 'Flat backdrop', subtitle: 'Never really pulled me in' },
      mid: { title: 'Clear enough', subtitle: 'Nice vibe in stretches' },
      high: { title: 'Very immersive', subtitle: 'Felt like being inside it' },
    },
    {
      1: 'Blank backdrop. Looked and sounded rushed or lifeless.',
      2: 'Very little mood, flat lighting, or distracting audio.',
      3: 'Generic look and score that blended into noise.',
      4: 'A few atmospheric shots surrounded by flat scenes.',
      5: 'Clear enough setting and audio without much lasting feel.',
      6: 'Good mood and a couple of great music cues or shots.',
      7: 'Strong sense of place, cohesive framing, and clean sound.',
      8: 'Rich world with memorable cinematography and music.',
      9: 'The mood and score stayed with me after the credits rolled.',
      10: 'Completely immersive. Unforgettable look, sound, and feel.',
    }
  ),
  w: makeGuide(
    'w',
    'Writing',
    'Did the dialogue and script work for you?',
    'This covers the screenplay: dialogue, humor, emotional beats, and subtext. Crisp, funny, poetic, or understated scripts all count.',
    'A movie with sparse dialogue can still score high if every line earns its spot.',
    [
      'Did dialogue sound natural and right for each character?',
      'Were there lines or jokes that stuck with you afterward?',
      'Did scenes show feelings cleanly instead of over-explaining?',
    ],
    {
      low: { title: 'Clunky lines', subtitle: 'Stiff dialogue or heavy exposition' },
      mid: { title: 'Gets it across', subtitle: 'Solid script, nothing flashy' },
      high: { title: 'Sharp script', subtitle: 'Loved the lines and rhythm' },
    },
    {
      1: 'Awkward, clunky dialogue kept pulling me out.',
      2: 'Heavy exposition or repetitive scenes tired me out.',
      3: 'Noticeably stiff or predictable lines throughout.',
      4: 'Decent moments, though the script stumbled too often.',
      5: 'Straightforward script that served the plot fine.',
      6: 'Natural enough with a few funny or memorable lines.',
      7: 'Clean, engaging writing that gave actors good material.',
      8: 'Sharp dialogue with beats I stopped to appreciate.',
      9: 'Smart, expressive writing from opening scene to credits.',
      10: 'Loved every scene. Every line landed just right.',
    }
  ),
  p: makeGuide(
    'p',
    'Plot',
    'Did the story flow cleanly and stick the landing?',
    'Plot is about structure, pacing, editing rhythm, and payoff. Whether it is a fast thriller or a quiet hangout movie, did the runtime feel earned?',
    'Open or quiet endings count as satisfying when they fit the story.',
    [
      'Did any act drag too long or rush past the good part?',
      'Did the editing keep scenes moving at the right rhythm?',
      'Did the ending feel earned by what came before?',
    ],
    {
      low: { title: 'Dragged or messy', subtitle: 'Lost the thread or flat ending' },
      mid: { title: 'Mostly worked', subtitle: 'A slow stretch or quick wrap-up' },
      high: { title: 'Tight and earned', subtitle: 'Great pacing and landing' },
    },
    {
      1: 'Felt aimless or confusing from start to finish.',
      2: 'Major pacing problems or dropped plot threads.',
      3: 'Kept checking the clock waiting for it to move.',
      4: 'Good premise, tripped over the middle or finale.',
      5: 'Standard arc. Predictable or uneven in spots.',
      6: 'Decent momentum with one slow stretch or rushed ending.',
      7: 'Well paced overall with a satisfying finish.',
      8: 'Strong build-up, clean turns, and a solid payoff.',
      9: 'Tightly structured with very few wasted scenes.',
      10: 'Great pacing start to finish. Every thread paid off.',
    }
  ),
  i: makeGuide(
    'i',
    'Intrigue',
    'Did it hold your attention the whole time?',
    'Intrigue measures pull: curiosity, tension, emotional stakes, or not wanting to pause the movie or glance at your phone.',
    'A gentle film you stayed absorbed in for two hours still scores high.',
    [
      'Did you forget about checking your phone while watching?',
      'Were you curious how scenes would play out next?',
      'Did you stay locked in all the way to the credits?',
    ],
    {
      low: { title: 'Hard to focus', subtitle: 'Kept drifting or checking time' },
      mid: { title: 'Steady interest', subtitle: 'Engaged once it got going' },
      high: { title: 'Locked in', subtitle: 'Never wanted to pause it' },
    },
    {
      1: 'Struggled to keep watching past the first act.',
      2: 'Checked my phone constantly just to get through.',
      3: 'Drifted often and had to rewind scenes.',
      4: 'Mild interest here and there, easy to pause.',
      5: 'Fine while playing, low urgency to see what happened next.',
      6: 'Picked up nicely in the second half.',
      7: 'Held my attention comfortably the whole evening.',
      8: 'Strong hook. Completely absorbed through key scenes.',
      9: 'Really gripping. Leaned forward from start to finish.',
      10: 'Could not look away for a second. Time flew by.',
    }
  ),
  l: makeGuide(
    'l',
    'Logic',
    'Did the world, choices, and direction make sense?',
    'Logic means internal consistency: did the movie follow its own rules, handle editing cleanly, and avoid jarring leaps just to force a twist?',
    'Small nitpicks you only notice later do not need to tank the score.',
    [
      'Did characters make believable choices for what they knew?',
      'Did the world rules stay consistent throughout?',
      'Did any twist feel unfairly contrived or rushed?',
    ],
    {
      low: { title: 'Broke its own rules', subtitle: 'Plot holes kept popping up' },
      mid: { title: 'Mostly believable', subtitle: 'One or two small leaps' },
      high: { title: 'Consistent and tight', subtitle: 'Everything clicked cleanly' },
    },
    {
      1: 'Nothing held up. Kept contradicting its own setup.',
      2: 'Characters acted absurdly just to force the ending.',
      3: 'Frequent coincidences and obvious continuity holes.',
      4: 'Asked for way more suspension of disbelief than earned.',
      5: 'A few wobbly moments, easy enough to shrug off.',
      6: 'Minor loose ends or contrived beats, otherwise sound.',
      7: 'Consistent world and believable choices most of the way.',
      8: 'Clear cause and effect. Setups paid off cleanly.',
      9: 'Very tight logic. Even early details lined up.',
      10: 'Rock-solid consistency. Every twist felt earned.',
    }
  ),
  e: makeGuide(
    'e',
    'Enjoyment',
    'Plain and simple: how much did you enjoy it?',
    'Your gut check. No defending, no trying to sound like a critic. A goofy comfort movie can score a 9, and a prestigious film that left you cold can score a 4.',
    'Go with the first feeling you had when the credits started.',
    [
      'Are you glad you spent tonight watching this?',
      'Did it fit the mood you were looking for?',
      'Would you recommend it to the right friend?',
    ],
    {
      low: { title: 'Not for me', subtitle: 'Glad the credits rolled' },
      mid: { title: 'Good watch', subtitle: 'Enjoyed it once, fairly happy' },
      high: { title: 'Loved it', subtitle: 'Big feelings or pure fun' },
    },
    {
      1: 'Really disliked it. Wish I had turned it off.',
      2: 'Almost nothing clicked for me personally.',
      3: 'Mostly dull or frustrating with rare fun moments.',
      4: 'Okay to try once, would not watch again.',
      5: 'Neutral and pleasant. Totally fine, nothing more.',
      6: 'Solidly enjoyable. Glad I watched it once.',
      7: 'Good time. Happy to recommend it to a friend.',
      8: 'Loved watching this. Hit the exact right note.',
      9: 'Huge favorite. Probably talking about it all month.',
      10: 'Loved every minute. Instant all-time favorite.',
    }
  ),
};

const MOVIE_DOC_GUIDES: Record<CawpileSlot, SlotGuide> = {
  ...MOVIE_NARRATIVE_GUIDES,
  c: makeGuide(
    'c',
    'Credibility',
    'Was it honest, fair, and well reported?',
    'Credibility asks whether the filmmakers backed up claims with real evidence, fair interviews, and clear context about what remained uncertain.',
    'Personal essay docs earn credibility through candor about their own lens.',
    [
      'Did claims feel grounded in footage, records, or firsthand voices?',
      'Were limits or opposing views acknowledged fairly?',
      'Did you trust the filmmakers framing?',
    ],
    {
      low: { title: 'Shaky framing', subtitle: 'Felt one-sided or loose' },
      mid: { title: 'Mostly fair', subtitle: 'Solid reporting with gaps' },
      high: { title: 'Well grounded', subtitle: 'Transparent and trustworthy' },
    },
    {
      1: 'Felt misleading, sloppy, or heavily manipulated.',
      2: 'Strong bias with very little real evidence shown.',
      3: 'Vague sourcing left big questions unanswered.',
      4: 'Interesting footage, questionable conclusions.',
      5: 'Fair overview without digging very deep.',
      6: 'Mostly reliable with minor blind spots.',
      7: 'Well sourced and fair to its subjects.',
      8: 'Thorough reporting that earned my confidence.',
      9: 'Careful, nuanced, and honest throughout.',
      10: 'Model journalism with real clarity and care.',
    }
  ),
  p: makeGuide(
    'p',
    'Personal impact',
    'Did it change how you think or stick with you?',
    'Covers whether the film left a mark: fresh understanding, empathy, curiosity, or a fact you want to share with a friend.',
    'Even one sharp insight counts as real impact.',
    [
      'Did you walk away seeing the topic more clearly?',
      'Did it give you something worth telling a friend?',
      'Will parts of it stay with you months from now?',
    ],
    {
      low: { title: 'No lasting spark', subtitle: 'Already fading from memory' },
      mid: { title: 'Neat takeaways', subtitle: 'A few good points to keep' },
      high: { title: 'Eye-opening', subtitle: 'Shifted how I see things' },
    },
    {
      1: 'Left no impression. Nothing new landed for me.',
      2: 'Barely remembered a takeaway the next day.',
      3: 'One minor trivia fact, otherwise unchanged.',
      4: 'Interesting in the moment, unlikely to stick.',
      5: 'Confirmed things I already thought, framed nicely.',
      6: 'Learned several neat details worth sharing.',
      7: 'Broadened how I think about the subject.',
      8: 'Sparked new curiosity or real lasting insight.',
      9: 'Changed a view I held or deepened real empathy.',
      10: 'One of those rare films that genuinely stays with you.',
    }
  ),
};

const GAME_STORY_GUIDES: Record<CawpileSlot, SlotGuide> = {
  c: makeGuide(
    'c',
    'Characters',
    'Did the cast feel memorable and real?',
    'Think about protagonists, companions, voice work, and how much you cared about the people sharing your playthrough.',
    'A silent protagonist or expressive robot companion counts just as much as a huge RPG party.',
    [
      'Did at least one character stick with you after turning the game off?',
      'Did companions feel distinct instead of interchangeable?',
      'Did their actions match who they were written to be?',
    ],
    {
      low: { title: 'Flat or forgettable', subtitle: 'Hard to care who was who' },
      mid: { title: 'Likable enough', subtitle: 'Enjoyed a few, forgot the rest' },
      high: { title: 'Memorable cast', subtitle: 'Genuinely miss them already' },
    },
    {
      1: 'Nobody stood out. I barely remember a single character.',
      2: 'Cast felt like quest dispensers with thin personality.',
      3: 'Lots of cliches or wooden voice acting.',
      4: 'One brief spark, mostly forgettable or grating.',
      5: 'Okay cast that did their jobs fine.',
      6: 'A couple of standout characters carried lighter roles.',
      7: 'Cared about the main crew and enjoyed their banter.',
      8: 'Distinct personalities, real flaws, and great chemistry.',
      9: 'Rich, heartfelt cast that stayed with me afterward.',
      10: 'Favorite game cast in years. Felt like saying goodbye to friends.',
    }
  ),
  a: makeGuide(
    'a',
    'Atmosphere',
    'Did the art, audio, and world draw you in?',
    'Covers art direction, music, sound effects, lighting, and how good it felt just to stand around inside the game world.',
    'Stylized pixel art or cozy lo-fi audio can easily earn a 10 over realism.',
    [
      'Did areas feel distinct, readable, and easy to sink into?',
      'Are any soundtrack themes still stuck in your head?',
      'Did sound effects make actions feel crisp and satisfying?',
    ],
    {
      low: { title: 'Bland or cluttered', subtitle: 'Hard to read or flat audio' },
      mid: { title: 'Nice vibes', subtitle: 'Clean art and pleasant sound' },
      high: { title: 'Stunning world', subtitle: 'Easy to get completely lost in' },
    },
    {
      1: 'Cluttered visuals or harsh loops made me mute it.',
      2: 'Flat art and thin audio with little personality.',
      3: 'Repetitive zones that blended together quickly.',
      4: 'Cute ideas weighed down by messy readability.',
      5: 'Clean, functional look and pleasant enough music.',
      6: 'Attractive world with a few standout tracks.',
      7: 'Cohesive art direction and strong soundtrack.',
      8: 'Memorable environments and punchy audio design.',
      9: 'Gorgeous art and music I already added to a playlist.',
      10: 'Unforgettable visual and audio identity start to finish.',
    }
  ),
  w: makeGuide(
    'w',
    'Writing',
    'Did the dialogue, lore, and themes land?',
    'Includes dialogue, humor, world-building notes, journals, and emotional storytelling. Short, punchy writing counts when it matches the vibe.',
    'Environmental storytelling with minimal text still counts as strong writing.',
    [
      'Did dialogue feel crisp instead of bloated?',
      'Did you actually want to read optional notes or talk to NPCs?',
      'Did the themes or humor click with you?',
    ],
    {
      low: { title: 'Skipped text', subtitle: 'Bloated or clunky lines' },
      mid: { title: 'Solid script', subtitle: 'Clear and pleasant to read' },
      high: { title: 'Sharp writing', subtitle: 'Loved the voice and themes' },
    },
    {
      1: 'Wanted to skip every single cutscene and text box.',
      2: 'Awkward phrasing or bloated walls of text.',
      3: 'Thin excuse to point me to the next waypoint.',
      4: 'Good premise, uneven dialogue or clunky lore dumps.',
      5: 'Clean, serviceable script that kept things moving.',
      6: 'Several funny, warm, or clever lines stood out.',
      7: 'Well written story that added real emotional weight.',
      8: 'Sharp dialogue and rich lore I stopped to explore.',
      9: 'Genuinely moving writing that lingered afterward.',
      10: 'Loved reading every line. Favorite game script in ages.',
    }
  ),
  p: makeGuide(
    'p',
    'Play & Pacing',
    'Did it feel good to play and respect your time?',
    'Combines controls, moment-to-moment game feel, level flow, and whether the campaign stayed brisk instead of dragging with filler.',
    'Simple two-button mechanics and helpful checkpoints deserve real credit.',
    [
      'Did controls feel responsive and natural?',
      'Did checkpoints, fast travel, and pacing feel fair?',
      'Did it finish before wearing out its welcome?',
    ],
    {
      low: { title: 'Clunky or padded', subtitle: 'Stiff feel or too much filler' },
      mid: { title: 'Mostly smooth', subtitle: 'Fun with one slow stretch' },
      high: { title: 'Crisp and brisk', subtitle: 'Felt great and respected time' },
    },
    {
      1: 'Stiff controls and exhausting filler throughout.',
      2: 'Floaty mechanics or heavy grind drowned out the fun.',
      3: 'Core loop grew repetitive long before the ending.',
      4: 'Workable controls, uneven pacing or rough middle.',
      5: 'Standard feel and length that got the job done.',
      6: 'Smooth to play with one slow chapter or detour.',
      7: 'Satisfying controls and respectful, steady pacing.',
      8: 'Tight, snappy mechanics and a well-shaped campaign.',
      9: 'Rewarding to play with zero wasted hours.',
      10: 'Best-in-class feel and pacing from opening to credits.',
    }
  ),
  i: makeGuide(
    'i',
    'Intrigue',
    'Did you keep wanting one more session?',
    'Intrigue covers curiosity and pull: mystery, story hooks, cool upgrades, or looking forward to booting it up after a long day.',
    'A cozy game you happily returned to every evening still scores high.',
    [
      'Did you think about what to try next between sessions?',
      'Was it easy to pick back up after a day or two off?',
      'Did you catch yourself playing past your planned stopping time?',
    ],
    {
      low: { title: 'Hard to boot up', subtitle: 'Lost momentum early' },
      mid: { title: 'Steady pull', subtitle: 'Fun once I launched it' },
      high: { title: 'Hard to stop', subtitle: 'Kept playing one more quest' },
    },
    {
      1: 'Felt like a chore every time I launched it.',
      2: 'Rushed the ending just to clear my backlog.',
      3: 'Had to force myself back after breaks.',
      4: 'Mild curiosity here and there, easy to drop.',
      5: 'Pleasant while open, low urge to jump back in.',
      6: 'Picked up nicely once the map opened.',
      7: 'Looked forward to playing most evenings.',
      8: 'Strong hook. Regularly played past my timer.',
      9: 'Kept thinking about it between sessions.',
      10: 'Completely hooked. Stayed up way too late playing.',
    }
  ),
  l: makeGuide(
    'l',
    'Logic',
    'Did rules, puzzles, and UI make sense?',
    'Logic means fairness and clarity: readable UI, consistent rules, smart puzzles, clear goals, and world logic that plays fair.',
    'Having to glance up one hint does not need to ruin a high score.',
    [
      'Were goals and mechanics clear without constant wikis?',
      'Did puzzles, combat, or systems follow consistent rules?',
      'Did the ending and story twists feel earned?',
    ],
    {
      low: { title: 'Confusing or unfair', subtitle: 'Unclear cues or broken rules' },
      mid: { title: 'Mostly fair', subtitle: 'One or two frustrating spots' },
      high: { title: 'Clever and clear', subtitle: 'Everything clicked cleanly' },
    },
    {
      1: 'Confusing UI, unfair spikes, or broken systems.',
      2: 'Constant guesswork and contradictory mechanics.',
      3: 'Kept needing outside guides for unclear objectives.',
      4: 'Rough edges or obtuse puzzles slowed me down.',
      5: 'A few wobbly rules, manageable enough overall.',
      6: 'Mostly clear with minor rough UI or loose ends.',
      7: 'Fair design, readable cues, and consistent world.',
      8: 'Clever puzzles and clean, intuitive systems.',
      9: 'Very smart design where everything connected cleanly.',
      10: 'Rock-solid logic, fairness, and clarity throughout.',
    }
  ),
  e: makeGuide(
    'e',
    'Enjoyment',
    'Plain and simple: how glad are you that you played it?',
    'Your pure gut check with zero obligation to match review scores. Cozy comfort games and chaotic favorites both belong high here.',
    'Trust your honest first feeling right now.',
    [
      'Did it fit your mood and energy?',
      'Are you glad you spent your hours here?',
      'Would you recommend it to a friend with similar taste?',
    ],
    {
      low: { title: 'Glad to stop', subtitle: 'Just was not for me' },
      mid: { title: 'Fun enough', subtitle: 'Nice time while it lasted' },
      high: { title: 'Loved playing', subtitle: 'Instant highlight for me' },
    },
    {
      1: 'Really disliked it. Wish I had stopped early.',
      2: 'Rarely had fun despite giving it a fair shot.',
      3: 'Mostly tedious or frustrating with brief sparks.',
      4: 'Okay to try, would not replay or return.',
      5: 'Neutral and pleasant enough. Easy to move on.',
      6: 'Solid fun. Happy to have experienced it once.',
      7: 'Good time that kept me smiling most sessions.',
      8: 'Loved my hours with this game.',
      9: 'Standout favorite of my gaming year.',
      10: 'Total joy. Instant all-time favorite game.',
    }
  ),
};

const GAME_REPLAY_GUIDES: Record<CawpileSlot, SlotGuide> = {
  ...GAME_STORY_GUIDES,
  c: {
    ...GAME_STORY_GUIDES.p,
    slot: 'c',
    name: 'Controls',
    shortPrompt: 'Were the controls crisp, responsive, and comfortable?',
  },
  w: makeGuide(
    'w',
    'World & Variety',
    'Did maps, builds, or modes keep runs fresh?',
    'Covers variety across loadouts, characters, biomes, modifiers, or secrets that reward trying something new.',
    'Tight, distinct options beat hundreds of tiny stat tweaks.',
    [
      'Did different builds or modes feel genuinely distinct?',
      'Were there fun secrets or goals worth chasing?',
      'Did areas stay interesting after repeat visits?',
    ],
    {
      low: { title: 'Samey fast', subtitle: 'Very few real options' },
      mid: { title: 'Good mix', subtitle: 'Decent ways to shake it up' },
      high: { title: 'Tons of variety', subtitle: 'Always fresh angles to try' },
    },
    {
      1: 'Every run played and looked identically.',
      2: 'Very few choices and almost no surprise.',
      3: 'One dominant strategy flattened everything else.',
      4: 'Variety existed mostly as minor cosmetic tweaks.',
      5: 'Enough content for a solid handful of runs.',
      6: 'Fun build tweaks kept runs interesting.',
      7: 'Good spread of strategies, modes, or maps.',
      8: 'Deep, playful systems that reward experimenting.',
      9: 'Dozens of hours in and still discovering synergies.',
      10: 'Astonishing variety without feeling bloated.',
    }
  ),
  p: {
    ...GAME_STORY_GUIDES.p,
    name: 'Pacing & Loop',
    shortPrompt: 'Did the core run loop flow cleanly?',
  },
  l: {
    ...GAME_STORY_GUIDES.l,
    name: 'Logic & Balance',
    shortPrompt: 'Did balance, synergies, and rules feel fair?',
  },
};

export const MODULES: ModuleDefinition[] = [
  {
    id: 'books',
    displayName: 'Books',
    shortName: 'Books',
    systemName: 'CAWPILE',
    tagline: 'Rate finished books with BookOrbit sync or Demo Library.',
    itemNounSingular: 'book',
    itemNounPlural: 'books',
    creatorLabel: 'Author',
    enabledByDefault: true,
    supportsManualAdd: false,
    plannedServices: ['BookOrbit'],
    defaultVariantId: 'fiction',
    variants: [
      { id: 'fiction', displayName: 'Fiction', shortName: 'Fiction', guides: makeBookGuides('fiction') },
      { id: 'nonfiction', displayName: 'Non-fiction', shortName: 'Non-fiction', guides: makeBookGuides('nonfiction') },
    ],
    sampleItems: () => createDemoBooks().map(mediaItemFromBook),
    initialSeedDraft: () => moduleDraftFromBookDraft(createSeedDraft()),
  },
  {
    id: 'movies',
    displayName: 'Movies',
    shortName: 'Movies',
    systemName: 'CAWPILE',
    tagline: 'Rate movies step by step using the 7-track CAWPILE method.',
    itemNounSingular: 'movie',
    itemNounPlural: 'movies',
    creatorLabel: 'Director',
    enabledByDefault: false,
    supportsManualAdd: true,
    plannedServices: ['Refract', 'Letterboxd', 'Trakt', 'Jellyfin'],
    defaultVariantId: 'narrative',
    variants: [
      { id: 'narrative', displayName: 'Narrative', shortName: 'Narrative', guides: MOVIE_NARRATIVE_GUIDES },
      { id: 'documentary', displayName: 'Documentary', shortName: 'Docs', guides: MOVIE_DOC_GUIDES },
    ],
    sampleItems: () => [
      {
        id: 'movie-harbor-lights',
        moduleId: 'movies',
        title: 'Harbor Lights at 3AM',
        subtitle: 'Tomasz Kowalski',
        metadataChips: ['2026', '114 min'],
        completedOn: '2026-12-27',
        mediaKind: 'movie',
        existingStars: null,
        rating: null,
        demoCoverStyle: { spineHex: '#E0523E', baseHex: '#1F4E8C', accentHex: '#F4C26B', inkHex: '#F6F1E7', badgeText: 'Drama' },
      },
      {
        id: 'movie-red-desert-express',
        moduleId: 'movies',
        title: 'Red Desert Express',
        subtitle: 'Sofia Lind',
        metadataChips: ['2026', '128 min'],
        completedOn: '2026-12-21',
        mediaKind: 'movie',
        existingStars: null,
        rating: null,
        demoCoverStyle: { spineHex: '#1F4E8C', baseHex: '#C94C38', accentHex: '#F7E6C4', inkHex: '#FFFDF8', badgeText: 'Thriller' },
      },
      {
        id: 'movie-quiet-glaciers',
        moduleId: 'movies',
        title: 'Quiet Glaciers',
        subtitle: 'Mei-Ling Chen',
        metadataChips: ['2025', '92 min'],
        completedOn: '2026-12-15',
        mediaKind: 'movie',
        existingStars: null,
        rating: null,
        demoCoverStyle: { spineHex: '#D9961A', baseHex: '#28665A', accentHex: '#E9D9A9', inkHex: '#F7F5EE', badgeText: 'Docs' },
      },
      {
        id: 'movie-copper-satellite',
        moduleId: 'movies',
        title: 'Copper Satellite',
        subtitle: 'Devon Brooks',
        metadataChips: ['2025', '137 min'],
        completedOn: '2026-11-30',
        mediaKind: 'movie',
        existingStars: 4.5,
        rating: {
          moduleId: 'movies',
          variantId: 'narrative',
          scores: { c: 8, a: 9, w: 8, p: 9, i: 9, l: 8, e: 9 },
          score: 8.6,
          stars: 4.5,
          ratedAt: '2026-11-30T00:00:00Z',
        },
        demoCoverStyle: { spineHex: '#E0523E', baseHex: '#2E3557', accentHex: '#F2A68D', inkHex: '#F7F3EB', badgeText: 'Sci-fi' },
      },
    ],
    initialSeedDraft: () => ({
      key: draftKey('movies', 'movie-harbor-lights'),
      moduleId: 'movies',
      itemId: 'movie-harbor-lights',
      itemTitle: 'Harbor Lights at 3AM',
      variantId: 'narrative',
      scores: { c: 9, a: 8, w: 9 },
      currentSlot: 'p',
      updatedAt: new Date().toISOString(),
    }),
  },
  {
    id: 'games',
    displayName: 'Video Games',
    shortName: 'Games',
    systemName: 'CAWPILE',
    tagline: 'Rate games step by step using the 7-track CAWPILE method.',
    itemNounSingular: 'game',
    itemNounPlural: 'games',
    creatorLabel: 'Studio',
    enabledByDefault: false,
    supportsManualAdd: true,
    plannedServices: ['Refract', 'Steam', 'Backloggd'],
    defaultVariantId: 'story',
    variants: [
      { id: 'story', displayName: 'Story', shortName: 'Story', guides: GAME_STORY_GUIDES },
      { id: 'replay', displayName: 'Replay', shortName: 'Replay', guides: GAME_REPLAY_GUIDES },
    ],
    sampleItems: () => [
      {
        id: 'game-signal-valley',
        moduleId: 'games',
        title: 'Signal Valley',
        subtitle: 'Northpine Interactive',
        metadataChips: ['18 hr', 'PC'],
        completedOn: '2026-12-26',
        mediaKind: 'game',
        existingStars: null,
        rating: null,
        demoCoverStyle: { spineHex: '#E0523E', baseHex: '#28665A', accentHex: '#E9D9A9', inkHex: '#F7F5EE', badgeText: 'Indie' },
      },
      {
        id: 'game-iron-orchard',
        moduleId: 'games',
        title: 'Iron Orchard',
        subtitle: 'Studio Kestrel',
        metadataChips: ['26 hr', 'Console'],
        completedOn: '2026-12-19',
        mediaKind: 'game',
        existingStars: null,
        rating: null,
        demoCoverStyle: { spineHex: '#1F4E8C', baseHex: '#B56A2B', accentHex: '#F6E5B8', inkHex: '#FFFDF8', badgeText: 'RPG' },
      },
      {
        id: 'game-drift-relay',
        moduleId: 'games',
        title: 'Drift Relay',
        subtitle: 'Paperlamp Games',
        metadataChips: ['11 hr', 'Switch'],
        completedOn: '2026-12-10',
        mediaKind: 'game',
        existingStars: null,
        rating: null,
        demoCoverStyle: { spineHex: '#D9961A', baseHex: '#2E3557', accentHex: '#F2A68D', inkHex: '#F7F3EB', badgeText: 'Arcade' },
      },
      {
        id: 'game-lantern-coast',
        moduleId: 'games',
        title: 'Lantern Coast',
        subtitle: 'Harbor Bell Studio',
        metadataChips: ['22 hr', 'PC'],
        completedOn: '2026-11-24',
        mediaKind: 'game',
        existingStars: 4.5,
        rating: {
          moduleId: 'games',
          variantId: 'story',
          scores: { c: 8, a: 9, w: 8, p: 9, i: 9, l: 8, e: 9 },
          score: 8.6,
          stars: 4.5,
          ratedAt: '2026-11-24T00:00:00Z',
        },
        demoCoverStyle: { spineHex: '#28665A', baseHex: '#1F4E8C', accentHex: '#CBE0F5', inkHex: '#F7F9FC', badgeText: 'Adventure' },
      },
    ],
    initialSeedDraft: () => ({
      key: draftKey('games', 'game-signal-valley'),
      moduleId: 'games',
      itemId: 'game-signal-valley',
      itemTitle: 'Signal Valley',
      variantId: 'story',
      scores: { c: 9, a: 8, w: 9 },
      currentSlot: 'p',
      updatedAt: new Date().toISOString(),
    }),
  },
];

export function getModule(id: RatingModuleId): ModuleDefinition {
  return MODULES.find((m) => m.id === id) ?? MODULES[0];
}

export function getModuleGuide(moduleDef: ModuleDefinition, variantId: string, slot: CawpileSlot): SlotGuide {
  const variant = moduleDef.variants.find((v) => v.id === variantId) ?? moduleDef.variants[0];
  return variant.guides[slot];
}

export function getModuleVariant(moduleDef: ModuleDefinition, variantId: string): ModuleVariantDefinition {
  return moduleDef.variants.find((v) => v.id === variantId) ?? moduleDef.variants[0];
}
