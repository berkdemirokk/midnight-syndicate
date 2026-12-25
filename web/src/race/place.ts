/** Where and when a race is run. Data only (no rendering), so the simulation and the career read it too. */
export type Time = 'night' | 'sunset' | 'day';
/** A stretch of one side where a landmark stands instead of the terrace: from s for len metres, set back that far behind the pavement. */
export interface Lot { what: 'church' | 'consulate' | 'square'; s: number; len: number; side: 1 | -1; set: number; }
export interface Place {
  name: { tr: string; en: string };
  /** Centre line of the closed loop, metres. Forward at heading 0 is -Z; start line at the first point; 1800 to 3000 m round. */
  pts: [number, number][];
  /** Water lies left of the road up to this distance along the lap; 0: inland. */
  sea: number;
  /** Pavement width, metres. */
  walk: number;
  /** floors(s, x): floors of the house standing at s, x in [0, 1). kinds: which photographic fronts. tall: storey height.
   *  block: share of rounded apartment blocks. arcade: every n-th front opens into a passage. */
  houses: { kinds: number[]; floors: (s: number, x: number) => number; tall: number; block: number; arcade: number };
  /** Shares of pavement slots and shop fronts; garland: metres between strings of lights (0: none). */
  street: { parked: number; trees: number; cafe: number; scooter: number; people: number; garland: number; smart?: boolean };
  lots: Lot[];
  /** Nostalgic tram: rails and overhead wire from the start line to here. */
  tram?: number;
  /** The one restaurant with the owner's sign: the first front on the right past this distance. */
  shato?: number;
}
export const PLACES: Record<'coast' | 'beyoglu' | 'nisantasi', Place> = {
  /** Coast road (sea on the left), inland turn, shop street back. */
  coast: { name: { tr: 'Boğaz Sahili', en: 'Bosphorus Shore' }, pts: [[0, 300], [0, 100], [-12, -100], [6, -300], [0, -470], [38, -575], [128, -598], [192, -530], [182, -400], [122, -300], [130, -180], [200, -80], [212, 60], [162, 170], [172, 290], [130, 388], [52, 402], [6, 365]],
    sea: 760, walk: 5.5, lots: [],
    houses: { kinds: [0, 1, 2, 3, 4, 5, 6, 7], floors: (s, x) => (s > 760 ? (x < 0.3 ? 2 : x < 0.75 ? 3 : 4) : x < 0.55 ? 2 : 3), tall: 1, block: 0, arcade: 0 },
    street: { parked: 0.25, trees: 0.75, cafe: 0.42, scooter: 0.15, people: 1, garland: 27 } },
  /** İstiklal and Taksim: one long tram street between tall old fronts, then tight turns back through the quarter. */
  beyoglu: { name: { tr: 'Beyoğlu', en: 'Beyoglu' }, pts: [[0, 350], [0, 150], [0, -80], [0, -300], [-4, -390], [30, -450], [100, -450], [130, -390], [125, -300], [170, -230], [240, -220], [265, -150], [230, -80], [150, -60], [110, -5], [125, 70], [200, 90], [238, 155], [214, 232], [150, 250], [112, 300], [135, 375], [102, 436], [40, 436], [5, 400]],
    sea: 0, walk: 5.5, tram: 660,
    lots: [{ what: 'square', s: 55, len: 96, side: 1, set: 26 }, { what: 'church', s: 392, len: 30, side: -1, set: 9 }, { what: 'consulate', s: 560, len: 40, side: 1, set: 10 }],
    houses: { kinds: [1, 3, 5, 7, 4, 1, 6, 5, 0, 3, 2], floors: (_s, x) => (x < 0.25 ? 3 : x < 0.75 ? 4 : 5), tall: 1.08, block: 0, arcade: 9 },
    street: { parked: 0.12, trees: 0, cafe: 0.22, scooter: 0.1, people: 1.7, garland: 15 } },
  /** Nişantaşı: a flowing boulevard, wide pavements, plane trees, rounded apartment blocks over bright shop windows. */
  nisantasi: { name: { tr: 'Nişantaşı', en: 'Nisantasi' }, pts: [[0, 300], [0, 120], [22, -40], [-6, -200], [8, -340], [90, -430], [220, -440], [320, -370], [330, -250], [270, -150], [290, -20], [370, 80], [380, 210], [300, 300], [200, 290], [130, 360], [60, 420], [10, 380]],
    sea: 0, walk: 7.5, shato: 90, lots: [],
    houses: { kinds: [1, 4, 7, 1], floors: (_s, x) => (x < 0.5 ? 4 : 5), tall: 1, block: 0.62, arcade: 0 },
    street: { parked: 0.15, trees: 1, cafe: 0.4, scooter: 0.1, people: 1.1, garland: 0, smart: true } },
};
export type PlaceId = keyof typeof PLACES;
