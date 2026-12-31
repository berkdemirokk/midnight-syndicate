/** Where and when a race is run. Data only (no rendering), so the simulation and the career read it too. */
export type Time = 'night' | 'sunset' | 'day';
/** A stretch of one side where a landmark stands instead of the terrace: from s for len metres, set back that far behind the pavement. */
export interface Lot { what: 'church' | 'consulate' | 'square' | 'tower' | 'mosque' | 'school' | 'screens' | 'rail' | 'basilica' | 'duomo' | 'own' | 'tunnel'; s: number; len: number; side: 1 | -1; set: number;
  /** 'own' is built by the city's file (world/cities.ts). Its footprint for the sun's shade: z of the middle, half width, depth, height. */
  foot?: [number, number, number, number]; }
/** Every country has at least three cities; Istanbul's quarters count as one. */
export type Country = 'tr' | 'jp' | 'it';
export type Edge = [number, number] | { s: [number, number] };
export interface Place {
  country: Country;
  name: { tr: string; en: string };
  /** Centre line of the closed loop, metres. Forward at heading 0 is -Z; start line at the first point; 1800 to 3200 m round. */
  pts: [number, number][];
  /** Water lies left of the road up to this distance along the lap; 0: inland. */
  sea: number;
  /** Pavement width, metres. */
  walk: number;
  /** The carriageway's half width along the lap: [distance, metres from the centre line to the kerb], eased between marks and round the line. Default 7.5 everywhere. */
  width?: [number, number][];
  /** Stretches with nothing built on one side, open to what lies beyond: [from, to, side (-1 left, 1 right), what]. */
  open?: [number, number, 1 | -1, 'water' | 'drop' | 'forest' | 'rock' | 'park'][];
  /** A strait across the lap: the land on each side as its edge from north to south, a corner [x, z] or a run of the left quay {s: [from, to]}
   *  (from > to walks the lap backwards; may cross the line). Everything between the two lands is water; the road crosses it on its own deck. */
  strait?: { east: Edge[]; west: Edge[] };
  /** Where the land follows the road (world/hills.ts 'road'): its height in metres along the lap, eased between marks [s, m]. Ramps only stand where it is level. */
  climb?: [number, number][];
  /** Where the quay along the water (s < sea) begins; before it the street has houses on both sides. */
  quay?: number;
  /** floors(s, x): floors of the house standing at s, x in [0, 1). kinds: which photographic fronts. tall: storey height.
   *  block: share of rounded apartment blocks. arcade: every n-th front opens into a passage. plain: the blocks are later, square-cornered
   *  concrete flats in paint, with balconies, a grocer or a door below and a tiled roof, not the early-modern kind over smart shops. */
  houses: { kinds: number[]; floors: (s: number, x: number) => number; tall: number; block: number; arcade: number; plain?: boolean;
    /** Old timber-and-brick row houses, built whole: narrow, two to four storeys, a bay window (cumba) on corbels over the lane, strong paint, shutters.
     *  climb(s, side): metres the house stands above the pavement on its stepped stone footing, so the flat lap reads as lanes up a hill. */
    cumba?: { climb: (s: number, side: number) => number };
    /** A Tokyo side street: narrow buildings of many tenants, a lit sign for every floor (world/tokyo.ts). */
    tokyo?: boolean;
    /** Rendered Italian town houses over arched shops, and that town's own far shore (world/italy.ts). */
    italy?: 'napoli' | 'como';
    /** Frontage of a house built by the city's file: least width, and how much more it may be. */
    front?: [number, number];
    /** Houses of the street's own kind (world/streets.ts) in place of the shared fronts and kits. */
    style?: 'napoli' | 'como' | 'roma' | 'glass' | 'galata' | 'bagdat' | 'yildirim' };
  /** Shares of pavement slots and shop fronts; garland: metres between strings of lights (0: none). wires: metres between the
   *  cables slung across the street from wall to wall, with concrete poles on the pavement (0: none). edge: what lines the bends,
   *  'barrier' (the default) the circuit's concrete barriers with chevrons, 'kerb' a residential street's high kerbs, steel bollards and a
   *  low guard rail on the outside, with cars and scooters parked along the bends too. Only the look: the simulation's walls are the same. */
  street: { parked: number; trees: number; cafe: number; scooter: number; people: number; garland: number; smart?: boolean; wires?: number; edge?: 'barrier' | 'kerb'; /** No town: no lamps, kerbs, pavements or street things; a gravel verge, guard rails over drops, forest and rock (world/wild.ts). */ wild?: boolean; /** Rows of plain houses filling the hillside behind the street fronts, up to this many metres back (world/wild.ts). */ terraces?: number;
    /** Metres between washing lines strung across the lane from window to window, below the lower of the two eaves (0: none). */
    laundry?: number;
    /** Front gardens: the blocks stand behind a clipped hedge this far in from the pavement's outer edge, metres (0: none). */
    garden?: number };
  lots: Lot[];
  /** Nostalgic tram: rails and overhead wire from the start line to here. */
  tram?: number;
  /** The one restaurant with the owner's sign: the first front on the right past this distance. */
  shato?: number;
  /** Lanes paved with stone setts between these distances along the lap (the rest is asphalt), and the water is a narrow inlet whose far bank is this close, metres. */
  setts?: [number, number]; inlet?: number;
  /** How the carriageway looks where the real street is laid in stone: look only, no other effect. */
  paving?: { from: number; to: number; stone: 'granite' | 'sampietrini' | 'pale' | 'basalt' };
}
/** A lap through a grid of blocks: corners of the street plan, each rounded to radius r (or its own third number), sampled every few metres. */
const blocks = (corners: ([number, number] | [number, number, number])[], r0: number, step = 8): [number, number][] => {
  const m = corners.length, path: [number, number][] = [];
  for (let i = 0; i < m; i++) {
    const [a, b, c] = [corners[(i + m - 1) % m], corners[i], corners[(i + 1) % m]], ux = b[0] - a[0], uz = b[1] - a[1], vx = c[0] - b[0], vz = c[1] - b[1], lu = Math.hypot(ux, uz);
    const r = b[2] ?? r0, turn = Math.atan2(ux * vz - uz * vx, ux * vx + uz * vz), t = r * Math.tan(Math.abs(turn) / 2);
    if (Math.abs(turn) < 0.004) { path.push([b[0], b[1]]); continue; }
    const p0: [number, number] = [b[0] - (ux / lu) * t, b[1] - (uz / lu) * t], side = Math.sign(turn), nx = (-uz / lu) * side, nz = (ux / lu) * side, o = [p0[0] + nx * r, p0[1] + nz * r], a0 = Math.atan2(p0[1] - o[1], p0[0] - o[0]), n = Math.max(2, Math.ceil((Math.abs(turn) * r) / 4));
    for (let k = 0; k <= n; k++) { const q = a0 + (turn * k) / n; path.push([o[0] + Math.cos(q) * r, o[1] + Math.sin(q) * r]); }
  }
  // the same spacing all round, so the spline through them neither bulges on the straights nor flattens the corners
  const out: [number, number][] = [], L = path.map((p, i) => Math.hypot(path[(i + 1) % path.length][0] - p[0], path[(i + 1) % path.length][1] - p[1])), total = L.reduce((x, y) => x + y, 0), n = Math.round(total / step);
  for (let k = 0, i = 0, acc = 0; k < n; k++) { const s = (k * total) / n; while (acc + L[i] < s) acc += L[i++]; const f = (s - acc) / L[i], p = path[i], q = path[(i + 1) % path.length]; out.push([Math.round((p[0] + (q[0] - p[0]) * f) * 100) / 100, Math.round((p[1] + (q[1] - p[1]) * f) * 100) / 100]); }
  return out;
};
export const PLACES: Record<'coast' | 'beyoglu' | 'nisantasi' | 'galata' | 'bagdat' | 'yildirim' | 'balat' | 'tokyo' | 'napoli' | 'como' | 'roma' | 'osaka' | 'kyoto' | 'izmir' | 'ankara' | 'uludag', Place> = {
  /** Coast road (sea on the left), inland turn, shop street back. */
  coast: { country: 'tr', name: { tr: 'Boğaz Sahili', en: 'Bosphorus Shore' },
    pts: blocks([[0, 270], [0, -190, 260], [45, -345, 200], [40, -480, 110], [-670, -480, 120], [-760, -300, 160], [-680, 40, 300], [-650, 270, 230], [-620, 380, 140], [-130, 545, 160], [0, 430, 150]], 170),
    sea: 420, walk: 6.5, lots: [], width: [[0, 10.5]],
    // the strait runs north to south through the lap: the start is the European shore road, the suspension bridge crosses high, the far shore comes
    // back down to the water and a low bridge brings the lap home; water on the left all the way round the shores, on both sides over the bridges
    // climbing to the bridge the land falls away to the water on the left; the Asian side is groves and open slopes down to the strait
    open: [[0, 440, -1, 'water'], [450, 845, -1, 'drop'], [850, 1300, -1, 'water'], [850, 1300, 1, 'water'], [1310, 1950, -1, 'drop'], [1310, 1950, 1, 'forest'], [1950, 2340, -1, 'water'], [1950, 2340, 1, 'forest'], [2345, 2745, -1, 'water'], [2345, 2745, 1, 'water'], [2830, 1e5, -1, 'water']],
    strait: { east: [[-95, -1700], [-105, -900], [-110, -500], { s: [425, -361] }, [-175, 547], [-170, 700], [-160, 1700]],
      west: [[-560, -1700], [-550, -900], [-540, -500], [-560, -300], [-600, -100], { s: [1950, 2335] }, [-570, 417], [-560, 600], [-550, 1700]] },
    climb: [[0, 0], [440, 0], [862, 40], [1300, 40], [1950, 0], [2280, 0], [2345, 5], [2745, 5], [2810, 0]],
    houses: { kinds: [0, 1, 2, 3, 4, 5, 6, 7], floors: (_s, x) => (x < 0.3 ? 3 : x < 0.75 ? 4 : 5), tall: 1, block: 0.3, arcade: 0 },
    street: { parked: 0.1, trees: 0.75, cafe: 0.2, scooter: 0.1, people: 0.8, garland: 0 } },
  /** İstiklal and Taksim: one long tram street between tall old fronts, then tight turns back through the quarter. */
  beyoglu: { country: 'tr', name: { tr: 'Beyoğlu', en: 'Beyoglu' }, pts: blocks([[0, 300], [0, -360, 40], [200, -360, 40], [260, -210, 60], [190, -70, 50], [300, 60, 60], [420, 140, 90], [420, 360, 70], [100, 390, 50], [0, 390, 30]], 40),
    sea: 0, walk: 5.5, tram: 2140, width: [[0, 6]],
    lots: [{ what: 'square', s: 55, len: 96, side: 1, set: 26 }, { what: 'church', s: 392, len: 30, side: -1, set: 9 }, { what: 'consulate', s: 560, len: 40, side: 1, set: 10 }],
    paving: { from: 0, to: 2144, stone: 'granite' },
    houses: { kinds: [1, 3, 5, 7, 4, 1, 6, 5, 0, 3, 2], floors: (_s, x) => (x < 0.3 ? 4 : x < 0.75 ? 5 : 6), tall: 1.14, block: 0, arcade: 9 },
    street: { parked: 0, trees: 0, cafe: 0.04, scooter: 0.1, people: 1.7, garland: 9 } },
  /** Nişantaşı: a flowing boulevard, wide pavements, plane trees, rounded apartment blocks over bright shop windows. */
  nisantasi: { country: 'tr', name: { tr: 'Nişantaşı', en: 'Nisantasi' }, pts: blocks([[0, 350], [0, -160, 60], [-340, -160, 60], [-340, 20, 150], [-230, 170, 90], [-360, 310, 90], [-230, 450, 60], [-150, 450, 36], [-150, 320, 40], [-56, 320, 40], [-56, 470, 28], [0, 470, 28]], 40),
    sea: 0, walk: 7.5, shato: 90, lots: [], width: [[0, 6.4]], open: [[560, 880, -1, 'park'], [1100, 1420, -1, 'park']], // Macka-like: a park inside the ring of blocks
    houses: { kinds: [1, 4, 7, 1], floors: (_s, x) => (x < 0.4 ? 5 : x < 0.8 ? 6 : 8), tall: 1, block: 1, arcade: 0, style: 'glass', front: [14, 7] }, // every front a clean modern block over plate glass
    street: { parked: 0.15, trees: 1, cafe: 0.08, scooter: 0.1, people: 1.1, garland: 0, smart: true } },
  /** Galata: the old tower over its little square, then one bend after another through close, tall streets. */
  galata: { country: 'tr', name: { tr: 'Galata', en: 'Galata' }, pts: blocks([[0, 330], [0, -140, 50], [160, -280, 70], [360, -220, 70], [420, -40, 60], [290, 40, 32], [440, 110, 32], [290, 180, 32], [440, 250, 32], [290, 320, 32], [260, 420, 60], [0, 420, 40]], 40),
    sea: 0, walk: 5, lots: [{ what: 'tower', s: 130, len: 60, side: -1, set: 33 }], width: [[0, 5.6]], setts: [640, 1760], // the zigzag up the hill is cobbled
    // from a terrace above the quays down to the water, up the zigzag of lanes to the tower and back along the hill
    climb: [[0, 20], [440, 20], [700, 14], [1150, 10], [1640, 40], [1740, 40], [1870, 20], [2045, 20]],
    // the start is a lane between old houses with the tower ahead; past the tower the terrace opens over the Golden Horn
    open: [[260, 470, -1, 'drop'], [1880, 1985, -1, 'drop']], strait: { east: [[-75, -1600], [-75, 1600]], west: [[-560, -1600], [-560, 1600]] },
    houses: { kinds: [3, 5, 0, 7, 2, 6, 1, 4], floors: (_s, x) => (x < 0.5 ? 2 : x < 0.9 ? 3 : 4), tall: 0.96, block: 1, arcade: 0, style: 'galata', front: [5.5, 2.5] }, // low old houses on the steep lanes
    street: { parked: 0.08, trees: 0, cafe: 0.12, scooter: 0.3, people: 1.5, garland: 19, edge: 'kerb' } },
  /** Bağdat Caddesi: the longest and quickest road, wide pavements under plane trees, apartment blocks over the shops. */
  bagdat: { country: 'tr', name: { tr: 'Bağdat Caddesi', en: 'Bagdat Avenue' }, pts: blocks([[0, 500], [0, -600, 70], [300, -600, 70], [340, -420, 220], [395, -180, 300], [335, 70, 300], [390, 330, 260], [330, 600, 80], [0, 600, 70]], 70),
    sea: 0, walk: 12, lots: [], width: [[0, 9]], open: [[40, 560, -1, 'park'], [1500, 2120, -1, 'park']], // the shore park along the start and again round the far side (a real shore here laid the flat sea-side land over the rolling road) // the widest city street: two lanes each way under the plane trees
    houses: { kinds: [4, 1, 7, 2], floors: (_s, x) => (x < 0.5 ? 5 : x < 0.85 ? 6 : 7), tall: 1, block: 1, arcade: 0, style: 'bagdat', front: [16, 6] }, // tall blocks of flats from the 1970s on, unlike the old town
    street: { parked: 0.2, trees: 1, cafe: 0.5, scooter: 0.15, people: 0.85, garland: 0, smart: true, garden: 3.2 } },
  /** Yıldırım Mahallesi: one long avenue past the mosque square, then right angle after right angle round the blocks of flats, cars on both kerbs, wires overhead.
   *  The corners are rounded wide (55 m): with tighter ones a car left alone, bounced round by the barriers, ran as fast as a careful driver. */
  yildirim: { country: 'tr', name: { tr: 'Yıldırım Mahallesi', en: 'Yildirim Quarter' },
    pts: blocks([[0, 280], [7, 130, 500], [-5, -30, 500], [4, -180, 500], [0, -300], [130, -300], [130, -185], [260, -185], [260, -300], [385, -300], [385, -40], [270, -40], [270, 100], [140, 100], [140, 215], [270, 215], [270, 340], [0, 340]], 55),
    width: [[0, 6], [598, 6], [678, 7.5], [948, 7.5], [1006, 6], [1086, 7.5], [1386, 7.5], [1466, 6], [1518, 7.5], [1788, 7.5], [1868, 6]], sea: 0, walk: 5, open: [[40, 640, -1, 'park'], [1800, 2150, -1, 'park']], lots: [{ what: 'mosque', s: 300, len: 62, side: 1, set: 30 }],
    houses: { kinds: [2, 6, 3, 5, 1], floors: (_s, x) => (x < 0.6 ? 1 : 2), tall: 1, block: 1, arcade: 0, style: 'yildirim', front: [9, 4] },
    street: { parked: 0.55, trees: 0.08, cafe: 0.12, scooter: 0.32, people: 1, garland: 0, wires: 22, edge: 'kerb' } },
  /** Balat: the Golden Horn shore road, water on the left, then up into the quarter's narrow cobbled lanes, bend after bend between rows of bay-windowed
   *  houses in strong paint, past the red-brick school on its terrace. */
  balat: { country: 'tr', name: { tr: 'Balat', en: 'Balat' },
    pts: blocks([[0, 300], [0, 80, 22], [-60, 80, 22], [-60, -60, 24], [80, -60, 22], [80, -140, 18], [160, -130, 18], [160, -50, 16], [230, -50, 19], [230, 50, 16], [150, 50, 16], [150, 140, 18], [260, 140, 20], [260, 260, 16], [180, 260, 16], [180, 350, 20], [250, 350, 18], [250, 450, 24], [60, 450, 24], [60, 570, 22], [-50, 570, 20], [-50, 420, 18], [0, 420, 18]], 20, 6),
    sea: 450, quay: 215, walk: 1.6, setts: [0, 2180], inlet: 640, lots: [],
    // the Golden Horn lies all along the outside of the lap's west side: the quay, the jog round the first lanes, the way back down
    // the grid is a narrow cobbled street between houses, the water a block away; the quay starts at the jog
    strait: { east: [[-85, -1600], [-85, -95], { s: [462, 215] }, [-24, 95], [-24, 400], [-58, 404], { s: [2110, 1870] }, [80, 600], [80, 1600]], west: [] }, width: [[0, 4.6], [180, 4.6], [230, 5.2], [440, 5.2], [500, 4.4], [2100, 4.4], [2200, 4.6]],
    climb: [[0, 0], [450, 0], [650, 14], [900, 30], [1150, 42], [1400, 40], [1650, 23], [1880, 4], [1950, 0]],
    houses: { kinds: [0, 4], floors: (_s, x) => (x < 0.3 ? 2 : x < 0.8 ? 3 : 4), tall: 0.95, block: 0, arcade: 0, cumba: { climb: () => 0 } },
    street: { parked: 0, trees: 0.04, cafe: 0.2, scooter: 0.3, people: 0.9, garland: 0, edge: 'kerb', laundry: 21, terraces: 70 } },
  /** Uludağ: no town at all. Up a forest mountainside on a ladder of hairpins, over the crest, and down the far side on long fast bends with the valley falling away on the right. */
  uludag: { country: 'tr', name: { tr: 'Uludağ', en: 'Uludag' },
    pts: blocks([[150, 230], [150, -60, 24], [198, -60, 24], [198, 160, 24], [246, 160, 24], [246, -100, 24], [294, -100, 24], [294, 120, 40], [410, 140, 60], [440, -100, 80], [340, -290, 80], [130, -330, 80], [-60, -220, 80], [-100, 40, 90], [-30, 290, 80], [80, 380, 60], [150, 360, 50]], 40, 6),
    sea: 0, walk: 1.5, lots: [], width: [[0, 6], [260, 5.2], [1050, 5.2], [1150, 6]],
    // the grid stands part way up, between forest; the ladder climbs through it; the long loop round the top has the valley on its outside (right)
    // and the mountain cut into a rock face on its inside, until the forest closes in again on the way back down
    open: [[0, 1050, -1, 'forest'], [0, 1050, 1, 'forest'], [1050, 2600, 1, 'drop'], [1050, 2300, -1, 'rock'], [2300, 2600, -1, 'forest'], [2600, 1e5, -1, 'forest'], [2600, 1e5, 1, 'forest']],
    climb: [[0, 12], [90, 12], [880, 66], [1000, 68], [1450, 90], [1800, 86], [2580, 0], [2710, 12]],
    houses: { kinds: [0], floors: () => 2, tall: 1, block: 0, arcade: 0 },
    street: { parked: 0, trees: 0, cafe: 0, scooter: 0, people: 0, garland: 0, wild: true } },
  /** Tokyo: a neon avenue past a crossing under giant screens, then block after block of narrow buildings with a sign for every floor. */
  tokyo: { country: 'jp', name: { tr: 'Tokyo', en: 'Tokyo' },
    pts: blocks([[0, 320], [0, 40], [-34, -130], [-34, -330], [70, -330, 38], [70, -230, 38], [160, -230, 38], [160, -400, 38], [280, -400, 38], [280, -110, 38], [190, -110, 38], [190, 10, 38], [340, 10, 38], [340, 150, 38], [240, 150, 38], [240, 270, 38], [390, 270, 34], [390, 420, 40], [20, 420]], 52),
    width: [[0, 6]], sea: 0, walk: 4.5, lots: [{ what: 'screens', s: 330, len: 58, side: 1, set: 24 }, { what: 'rail', s: 552, len: 13, side: 1, set: 0 }, { what: 'rail', s: 552, len: 13, side: -1, set: 0 }],
    houses: { kinds: [1], floors: (_s, x) => (x < 0.2 ? 4 : x < 0.55 ? 6 : x < 0.85 ? 7 : 9), tall: 1, block: 1, arcade: 0, tokyo: true },
    street: { parked: 0.1, trees: 0, cafe: 0, scooter: 0.18, people: 1.7, garland: 0, wires: 26 } },
  /** Naples: along the bay with the volcano across the water, past the castle, then up between tall houses hung with washing. */
  napoli: { country: 'it', name: { tr: 'Napoli', en: 'Naples' }, pts: [[0, 320], [-26, 150], [-78, 0], [-92, -170], [-56, -330], [4, -450], [70, -540], [170, -560], [240, -490], [236, -380], [170, -300], [180, -190], [270, -130], [350, -60], [340, 60], [240, 90], [190, 170], [230, 270], [200, 370], [110, 410], [30, 400]],
    width: [[0, 8], [710, 8], [790, 4.8], [1150, 4.8], [1254, 7.5], [1524, 7.5], [1604, 6], [1726, 6], [1806, 7.5], [2076, 7.5], [2156, 6]], sea: 740, walk: 5.5, lots: [{ what: 'basilica', s: 1210, len: 64, side: 1, set: 30 }],
    paving: { from: 740, to: 1e5, stone: 'basalt' },
    houses: { kinds: [1], floors: (s, x) => (s < 740 ? (x < 0.6 ? 3 : 4) : x < 0.4 ? 5 : x < 0.85 ? 6 : 7), tall: 1, block: 1, arcade: 0, italy: 'napoli', style: 'napoli', front: [6.5, 3] },
    street: { parked: 0.14, trees: 0.3, cafe: 0.4, scooter: 0.6, people: 1.5, garland: 0, laundry: 15 } },
  /** Como: the lake shore under dark mountains, a round hall on the water, then the old town and its cathedral square. */
  como: { country: 'it', name: { tr: 'Como', en: 'Como' }, pts: [[0, 340], [0, 200], [28, 120], [-22, 30], [-34, -70], [24, -170], [30, -300], [-6, -380], [24, -440], [110, -490], [210, -450], [240, -340], [180, -240], [190, -120], [280, -50], [290, 70], [200, 130], [170, 230], [220, 330], [160, 430], [50, 430]],
    width: [[0, 6.4], [1114, 6.4], [1194, 7.5], [1494, 7.5], [1574, 6.4], [1594, 6.4], [1674, 7.5], [1944, 7.5], [2024, 6.4]], sea: 720, walk: 5.5, open: [[760, 1150, -1, 'water'], [1990, 2290, -1, 'water']], lots: [{ what: 'duomo', s: 1180, len: 56, side: 1, set: 26 }],
    houses: { kinds: [1], floors: (_s, x) => (x < 0.7 ? 2 : 3), tall: 1, block: 1, arcade: 0, italy: 'como', style: 'como', front: [12, 5] },
    street: { parked: 0.12, trees: 0.8, cafe: 0.45, scooter: 0.3, people: 1.1, garland: 24, edge: 'kerb', garden: 2.6 } }, // villas behind hedges; a town street: a stone kerb, no racing kerb
  /** Rome: past the great arena, then round the old centre between ochre palaces to a fountain square. */
  roma: { country: 'it', name: { tr: 'Roma', en: 'Rome' },
    pts: blocks([[0, 340], [0, 190], [70, 150, 40], [70, 10, 40], [-30, -60, 45], [-30, -340, 50], [150, -440, 70], [340, -330, 110], [350, -110, 110], [210, -10, 40], [250, 120, 40], [430, 150, 100], [440, 380, 100], [120, 440, 60], [20, 430]], 52),
    width: [[0, 6.2], [82, 6.2], [162, 7.5], [432, 7.5], [512, 6.2], [1390, 6.2], [1470, 7.5], [1740, 7.5], [1820, 6.2]], sea: 0, walk: 6, lots: [{ what: 'own', s: 300, len: 84, side: 1, set: 14, foot: [-24, 34, 48, 26] }, { what: 'own', s: 1460, len: 50, side: 1, set: 17, foot: [-4, 18, 10, 18] }],
    paving: { from: -200, to: 1e5, stone: 'sampietrini' },
    open: [[520, 1000, 1, 'park'], [1540, 2300, 1, 'park']], // the ruins under the pines: columns of a temple standing and fallen in the grass
    houses: { kinds: [1], floors: (_s, x) => (x < 0.4 ? 4 : 5), tall: 1, block: 1, arcade: 0, front: [12, 6], style: 'roma' },
    street: { parked: 0.16, trees: 0.45, cafe: 0.5, scooter: 0.55, people: 1.5, garland: 0 } },
  /** Osaka: a canal lined with giant lit signs on the left, then the food streets behind it. */
  osaka: { country: 'jp', name: { tr: 'Osaka', en: 'Osaka' },
    pts: [[0, 310], [0, 30], [-32, -60], [-36, -190], [-4, -260], [-4, -330], [22, -440], [110, -490], [205, -445], [220, -345], [150, -260], [160, -155], [250, -110], [350, -165], [440, -95], [430, 35], [320, 85], [205, 60], [135, 130], [165, 235], [265, 290], [255, 390], [140, 435], [45, 420], [5, 370]],
    width: [[0, 7], [610, 7], [670, 6], [1030, 6], [1110, 7.5], [1380, 7.5], [1460, 6], [1966, 6], [2046, 7.5], [2316, 7.5], [2396, 6]], sea: 640, walk: 4.5, inlet: 640, lots: [{ what: 'own', s: 1660, len: 56, side: 1, set: 30, foot: [-8, 16, 24, 40] }],
    houses: { kinds: [1], floors: (_s, x) => (x < 0.3 ? 3 : x < 0.7 ? 5 : x < 0.92 ? 6 : 8), tall: 1, block: 1, arcade: 0, front: [6, 5] },
    street: { parked: 0.06, trees: 0, cafe: 0, scooter: 0.35, people: 1.8, garland: 0, wires: 30 } },
  /** Kyoto: dark timber town houses and paper lanterns, stone lanes, a five-storey pagoda and a row of red gates. */
  kyoto: { country: 'jp', name: { tr: 'Kyoto', en: 'Kyoto' },
    pts: [[0, 330], [0, 240], [34, 170], [30, 80], [-12, 20], [-14, -90], [22, -160], [24, -250], [12, -340], [70, -420], [150, -400], [170, -330], [130, -270], [150, -200], [220, -180], [250, -110], [200, -50], [230, 20], [320, 30], [380, -40], [450, 0], [440, 90], [360, 120], [320, 190], [350, 270], [300, 340], [230, 330], [180, 390], [100, 430], [20, 410]],
    width: [[0, 5.4]], sea: 0, walk: 4, setts: [420, 1500], lots: [{ what: 'own', s: 330, len: 60, side: 1, set: 30, foot: [-10, 7, 14, 38] }, { what: 'own', s: 1580, len: 44, side: 1, set: 18, foot: [-6, 8, 12, 10] }],
    paving: { from: -200, to: 1e5, stone: 'pale' },
    houses: { kinds: [1], floors: (_s, x) => (x < 0.85 ? 2 : 3), tall: 1, block: 1, arcade: 0, front: [6, 3.5] },
    street: { parked: 0.05, trees: 0.35, cafe: 0, scooter: 0.12, people: 1.1, garland: 0, edge: 'kerb' } },
  /** Izmir: the long quay with its palms and grass, the clock tower square, then the lanes of the old bazaar. */
  izmir: { country: 'tr', name: { tr: 'İzmir', en: 'Izmir' }, pts: [[0, 420], [0, 180], [8, -60], [-6, -300], [10, -500], [80, -590], [190, -580], [240, -480], [200, -370], [210, -250], [300, -180], [310, -60], [225, 20], [200, 140], [280, 230], [290, 350], [210, 440], [110, 500], [30, 490]],
    width: [[0, 9.5], [820, 9.5], [880, 6.2], [1222, 6.2], [1302, 7.5], [1602, 7.5], [1682, 6.2], [1702, 6.2], [1782, 7.5], [2082, 7.5], [2162, 6.2]], sea: 850, walk: 7, lots: [{ what: 'own', s: 1400, len: 60, side: 1, set: 30, foot: [15, 4, 8, 25] }],
    houses: { kinds: [1], floors: (s, x) => (s < 850 ? (x < 0.4 ? 6 : x < 0.8 ? 7 : 8) : x < 0.5 ? 2 : x < 0.85 ? 3 : 4), tall: 1, block: 1, arcade: 0, front: [10, 5] },
    street: { parked: 0.12, trees: 0, cafe: 0.5, scooter: 0.25, people: 1.4, garland: 24 } },
  /** Ankara: a broad boulevard of stone-faced offices and poplars, the old citadel floodlit on its hill, then the wooden houses below it. */
  ankara: { country: 'tr', name: { tr: 'Ankara', en: 'Ankara' },
    pts: blocks([[0, 380], [0, 100], [6, -150], [0, -380], [200, -480, 130], [380, -380, 130], [380, -60, 110], [560, 40, 130], [560, 360, 130], [300, 500, 110], [10, 460]], 58),
    width: [[0, 9.5]], sea: 0, walk: 7, lots: [{ what: 'own', s: 380, len: 70, side: 1, set: 34, foot: [-4, 30, 22, 22] }, { what: 'own', s: 1540, len: 50, side: 1, set: 24, foot: [-3, 4, 4, 12] }],
    houses: { kinds: [1], floors: (s, x) => (s < 1000 ? (x < 0.4 ? 5 : x < 0.8 ? 6 : 8) : x < 0.6 ? 2 : 3), tall: 1, block: 1, arcade: 0, front: [10, 6] },
    street: { parked: 0.22, trees: 0.9, cafe: 0.25, scooter: 0.08, people: 1.2, garland: 0 } },
};
export type PlaceId = keyof typeof PLACES;
/** Roads rebuilt to a new lap (2026-12-30: the Bosphorus and Balat; 2026-12-31: Beyoglu, Nisantasi, Galata and Bagdat, then the nine others: new laps or new road widths). A time set on the old lap is not a time on this one: their saved bests
 *  and ghosts are dropped once (career.ts readSave, modes.ts ghostKey), and the app posts their times to new boards (se.best.coast2,
 *  se.best.balat2 and the others ending in 2 in ios/GameCenter.swift), so an older version's times on the old lap stay on the old boards. */
export const MAP_REV: Partial<Record<PlaceId, number>> = { coast: 2, balat: 2, beyoglu: 2, nisantasi: 2, galata: 2, bagdat: 2, yildirim: 2, tokyo: 2, napoli: 2, como: 2, roma: 2, osaka: 2, kyoto: 2, izmir: 2, ankara: 2 };
/** The road tunnel of each lap, from and to along it (world/tunnel.ts). Look only. Clear of the water, the landmarks, the ramps and the side lanes. */
/** The height of the climb at s (see Place.climb): 0 where the place has none. */
export const climbAt = (id: PlaceId, s: number, L: number): number => {
  const marks = PLACES[id].climb; if (!marks) return 0; let a = marks[marks.length - 1], sa = a[0] - L, b = marks[0], sb = b[0];
  for (let k = 0; k < marks.length; k++) if (marks[k][0] <= s) { a = marks[k]; sa = a[0]; b = marks[(k + 1) % marks.length]; sb = k + 1 < marks.length ? b[0] : b[0] + L; }
  const u = sb > sa ? (s - sa) / (sb - sa) : 0; return a[1] + (b[1] - a[1]) * u * u * (3 - 2 * u);
};
export const TUNNEL: Record<PlaceId, [number, number]> = {
  coast: [0, 0], beyoglu: [1396, 1536], nisantasi: [816, 956], galata: [0, 0], bagdat: [0, 0], yildirim: [1894, 2034], balat: [0, 0], tokyo: [1840, 1950], uludag: [0, 0],
  napoli: [1020, 1160], como: [960, 1100], roma: [1052, 1192], osaka: [2478, 2618], kyoto: [2166, 2306], izmir: [2300, 2440], ankara: [1140, 1280],
};
/** How deep in the tunnel this distance along the lap is: 0 outside, 1 from 14 m behind a portal. */
/** Places with no tunnel have [0, 0]. */
export const hasTunnel = (place: PlaceId): boolean => TUNNEL[place][1] > TUNNEL[place][0];
export const tunnelAt = (place: PlaceId, s: number): number => { const [a, b] = TUNNEL[place]; if (b <= a) return 0; return Math.max(0, Math.min(1, (s - a) / 14, (b - s) / 14)); };
