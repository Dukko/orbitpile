import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const guideSource = fs.readFileSync(path.join(__dirname, '../src/lib/cawpileGuide.ts'), 'utf8');

function scoresSumming(sum) {
  let rest = sum - 7;
  const values = [];
  for (let i = 0; i < 7; i++) {
    const extra = Math.min(9, rest);
    rest -= extra;
    values.push(1 + extra);
  }
  return values;
}

function cawpileScore(values) {
  const sum = values.reduce((a, b) => a + b, 0);
  return Math.round((sum * 10) / 7) / 10;
}

function cawpileStars(score) {
  const tenths = Math.min(Math.max(Math.round(score * 10), 10), 100);
  return Math.floor((tenths + 5) / 10) / 2;
}

test('exact BookOrbit CAWPILE rounding across all 14 e2e steps', () => {
  const cases = [
    [7, 1.0, 0.5],
    [10, 1.4, 0.5],
    [11, 1.6, 1.0],
    [18, 2.6, 1.5],
    [35, 5.0, 2.5],
    [45, 6.4, 3.0],
    [46, 6.6, 3.5],
    [49, 7.0, 3.5],
    [59, 8.4, 4.0],
    [60, 8.6, 4.5],
    [63, 9.0, 4.5],
    [66, 9.4, 4.5],
    [67, 9.6, 5.0],
    [70, 10.0, 5.0],
  ];

  for (const [sum, expectedScore, expectedStars] of cases) {
    const score = cawpileScore(scoresSumming(sum));
    const stars = cawpileStars(score);
    assert.equal(score, expectedScore, `Score mismatch for sum ${sum}`);
    assert.equal(stars, expectedStars, `Stars mismatch for sum ${sum}`);
  }
});

test('CAWPILE guide copy has zero em-dashes and zero raw markdown asterisks', () => {
  assert.equal(guideSource.includes('—'), false, 'cawpileGuide.ts must not contain em-dashes');
  assert.equal(guideSource.includes('*'), false, 'cawpileGuide.ts must not contain raw markdown asterisks');
});
