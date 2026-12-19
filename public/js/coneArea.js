// An aimed cone (atlas_design.md → An aimed cone): its geometry, in Map Units.

// Half the cone's angle, in radians: it lies to either side of where the cone
// is aimed. The caller supplies the angle (atlas_config.yaml → Cone Angle).
export function halfAngleOf(degrees) {
  return Number(degrees) * Math.PI / 360;
}

// +origin+: { x, y, half } — the center of the caster's Token and half its Size.
// The cone opens from there toward (x, y) and reaches `size` past the caster's square.
export function coneGeometry(origin, x, y, size) {
  return { ox: origin.x, oy: origin.y, dir: Math.atan2(y - origin.y, x - origin.x), reach: size + origin.half };
}

export function inCone(g, halfAngle, px, py) {
  const dx = px - g.ox;
  const dy = py - g.oy;
  const dist = Math.hypot(dx, dy);
  if (dist > g.reach + 1e-9) return false;
  if (dist < 1e-9) return true;
  const off = Math.atan2(dy, dx) - g.dir;
  return Math.abs(Math.atan2(Math.sin(off), Math.cos(off))) <= halfAngle + 1e-9;
}
