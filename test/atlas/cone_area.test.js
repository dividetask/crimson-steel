import { test } from 'node:test';
import assert from 'node:assert/strict';
import { coneGeometry, halfAngleOf, inCone } from '../../public/js/coneArea.js';

// atlas_design.md → An aimed cone; cases in atlas_tests.md → An aimed cone.
// The caster's Token (Size 1) is at (10, 8): its center is (10.5, 8.5).
const origin = { x: 10.5, y: 8.5, half: 0.5 };
const center = (x, y) => [x + 0.5, y + 0.5];
const goblin = center(13, 8);   // due east, 3 squares
const hyena = center(13, 6);    // east and up
const gnoll = center(20, 8);    // due east, 10 squares
const quarter = halfAngleOf(90);

const caught = (aim, half, who) => inCone(coneGeometry(origin, aim[0], aim[1], 6), half, who[0], who[1]);

test('a cone reaches its size past the caster\'s own square', () => {
  const g = coneGeometry(origin, 14.5, 8.5, 6);
  assert.equal(g.reach, 6.5);
  assert.equal(g.dir, 0);
  assert.equal(inCone(g, quarter, 17, 8.5), true);
  assert.equal(inCone(g, quarter, 17.1, 8.5), false);
});

test('aimed due east it catches what lies within half its angle either side', () => {
  const aim = [14.5, 8.5];
  assert.equal(caught(aim, quarter, goblin), true);
  assert.equal(caught(aim, quarter, hyena), true);
  assert.equal(caught(aim, quarter, gnoll), false);
});

test('aimed to one side it lets go of what falls outside', () => {
  const aim = [13.5, 10.5];
  assert.equal(caught(aim, quarter, goblin), true);
  assert.equal(caught(aim, quarter, hyena), false);
});

test('its edge is inside', () => {
  // 45° off the aim, for a quarter circle.
  assert.equal(caught([14.5, 8.5], quarter, [12.5, 6.5]), true);
  assert.equal(caught([14.5, 8.5], quarter, [12.5, 6.4]), false);
});

test('the angle is the config\'s: a narrower cone catches less', () => {
  const narrow = halfAngleOf(60);
  assert.equal(caught([14.5, 8.5], narrow, goblin), true);
  assert.equal(caught([14.5, 8.5], narrow, hyena), false);
});

// The caller supplies the angle (atlas_config.yaml → Cone Angle): the module has no default.
test('half the angle given, in radians', () => {
  assert.equal(halfAngleOf(90), Math.PI / 4);
  assert.equal(halfAngleOf(120), Math.PI / 3);
});

test('aimed behind the caster it catches nothing in front', () => {
  assert.equal(caught([5.5, 8.5], quarter, goblin), false);
});
