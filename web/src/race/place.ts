/** Where and when a race is run. Data only (no rendering), so the simulation and the career read it too. */
export type Time = 'night' | 'sunset' | 'day';
export interface Place {
  name: { tr: string; en: string };
  /** Centre line of the closed loop, metres. Forward at heading 0 is -Z; start line at the first point; 1800 to 3000 m round. */
  pts: [number, number][];
}
export const PLACES = {
  /** Coast road (sea on the left), inland turn, shop street back. */
  coast: { name: { tr: 'Boğaz Sahili', en: 'Bosphorus Shore' }, pts: [[0, 300], [0, 100], [-12, -100], [6, -300], [0, -470], [38, -575], [128, -598], [192, -530], [182, -400], [122, -300], [130, -180], [200, -80], [212, 60], [162, 170], [172, 290], [130, 388], [52, 402], [6, 365]] },
} satisfies Record<string, Place>;
export type PlaceId = keyof typeof PLACES;
