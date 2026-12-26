/** Where and when a race is run. Data only (no rendering), so the simulation and the career read it too. */
export type Time = 'night' | 'sunset' | 'day';
/** A stretch of one side where a landmark stands instead of the terrace: from s for len metres, set back that far behind the pavement. */
export interface Lot { what: 'church' | 'consulate' | 'square' | 'tower'; s: number; len: number; side: 1 | -1; set: number; }
export interface Place {
  name: { tr: string; en: string };
  /** Centre line of the closed loop, metres. Forward at heading 0 is -Z; start line at the first point; 1800 to 3200 m round. */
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
export const PLACES: Record<'coast' | 'beyoglu' | 'nisantasi' | 'galata' | 'bagdat', Place> = {
  /** Coast road (sea on the left), inland turn, shop street back. */
  coast: { name: { tr: 'Boğaz Sahili', en: 'Bosphorus Shore' }, pts: [[0, 300], [0, 100], [-12, -100], [6, -300], [0, -470], [38, -575], [128, -598], [192, -530], [182, -400], [122, -300], [130, -180], [200, -80], [212, 60], [162, 170], [172, 290], [130, 388], [52, 402], [6, 365]],
    sea: 760, walk: 5.5, lots: [],
    houses: { kinds: [0, 1, 2, 3, 4, 5, 6, 7], floors: (s, x) => (s > 760 ? (x < 0.3 ? 2 : x < 0.75 ? 3 : 4) : x < 0.55 ? 2 : 3), tall: 1, block: 0, arcade: 0 },
    street: { parked: 0.15, trees: 0.75, cafe: 0.34, scooter: 0.15, people: 1, garland: 27 } },
  /** İstiklal and Taksim: one long tram street between tall old fronts, then tight turns back through the quarter. */
  beyoglu: { name: { tr: 'Beyoğlu', en: 'Beyoglu' }, pts: [[0, 350], [0, 150], [0, -80], [0, -300], [-4, -390], [30, -450], [100, -450], [130, -390], [125, -300], [170, -230], [240, -220], [265, -150], [230, -80], [150, -60], [110, -5], [125, 70], [200, 90], [238, 155], [214, 232], [150, 250], [112, 300], [135, 375], [102, 436], [40, 436], [5, 400]],
    sea: 0, walk: 5.5, tram: 660,
    lots: [{ what: 'square', s: 55, len: 96, side: 1, set: 26 }, { what: 'church', s: 392, len: 30, side: -1, set: 9 }, { what: 'consulate', s: 560, len: 40, side: 1, set: 10 }],
    houses: { kinds: [1, 3, 5, 7, 4, 1, 6, 5, 0, 3, 2], floors: (_s, x) => (x < 0.25 ? 3 : x < 0.75 ? 4 : 5), tall: 1.08, block: 0, arcade: 9 },
    street: { parked: 0.05, trees: 0, cafe: 0.14, scooter: 0.1, people: 1.7, garland: 15 } },
  /** Nişantaşı: a flowing boulevard, wide pavements, plane trees, rounded apartment blocks over bright shop windows. */
  nisantasi: { name: { tr: 'Nişantaşı', en: 'Nisantasi' }, pts: [[0, 300], [0, 120], [22, -40], [-6, -200], [8, -340], [90, -430], [220, -440], [320, -370], [330, -250], [270, -150], [290, -20], [370, 80], [380, 210], [300, 300], [200, 290], [130, 360], [60, 420], [10, 380]],
    sea: 0, walk: 7.5, shato: 90, lots: [],
    houses: { kinds: [1, 4, 7, 1], floors: (_s, x) => (x < 0.5 ? 4 : 5), tall: 1, block: 0.62, arcade: 0 },
    street: { parked: 0.15, trees: 1, cafe: 0.4, scooter: 0.1, people: 1.1, garland: 0, smart: true } },
  /** Galata: the old tower over its little square, then one bend after another through close, tall streets. */
  galata: { name: { tr: 'Galata', en: 'Galata' }, pts: [[0, 320], [0, 160], [4, 0], [-8, -140], [-50, -240], [-36, -350], [50, -400], [130, -350], [140, -240], [100, -140], [140, -50], [240, -60], [320, -130], [410, -90], [420, 20], [350, 90], [240, 70], [150, 100], [130, 200], [200, 270], [230, 370], [150, 440], [50, 430], [5, 385]],
    sea: 0, walk: 5, lots: [{ what: 'tower', s: 462, len: 60, side: 1, set: 33 }],
    houses: { kinds: [3, 5, 0, 7, 2, 6, 1, 4], floors: (_s, x) => (x < 0.35 ? 3 : x < 0.8 ? 4 : 5), tall: 1.02, block: 0, arcade: 13 },
    street: { parked: 0.08, trees: 0.12, cafe: 0.46, scooter: 0.3, people: 1.5, garland: 19 } },
  /** Bağdat Caddesi: the longest and quickest road, wide pavements under plane trees, apartment blocks over the shops. */
  bagdat: { name: { tr: 'Bağdat Caddesi', en: 'Bagdat Avenue' }, pts: [[0, 480], [0, 240], [14, 0], [-10, -240], [4, -470], [60, -600], [180, -630], [270, -540], [255, -400], [190, -270], [170, -120], [230, 20], [330, 130], [350, 280], [280, 400], [190, 480], [150, 600], [80, 650], [15, 590]],
    sea: 0, walk: 8, lots: [],
    houses: { kinds: [4, 1, 7, 2], floors: (_s, x) => (x < 0.3 ? 3 : x < 0.8 ? 4 : 5), tall: 0.98, block: 0.85, arcade: 0 },
    street: { parked: 0.2, trees: 1, cafe: 0.5, scooter: 0.15, people: 1.3, garland: 0, smart: true } },
};
export type PlaceId = keyof typeof PLACES;
