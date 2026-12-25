/** Phone lean to steering. No DOM: runs in tests. */
/** How far the phone leans for full lock, degrees. */
export const LOCK = { low: 34, normal: 26, high: 19 };
/** Gravity as the phone reports it to a steer of -1..1: the lean of the screen's bottom edge, whichever way up the phone is held. */
export function tiltSteer(x: number, y: number, z: number, angle: number, apple: boolean, sens: keyof typeof LOCK): number {
  const a = ((angle % 360) + 360) % 360, right = (a === 90 ? -y : a === 270 ? y : a === 180 ? -x : x) * (apple ? 1 : -1);
  const lean = (Math.asin(Math.max(-1, Math.min(1, right / (Math.hypot(x, y, z) || 1)))) * 180) / Math.PI, over = Math.max(0, Math.abs(lean) - 2);
  return Math.sign(lean) * Math.min(1, over / (LOCK[sens] - 2));
}
