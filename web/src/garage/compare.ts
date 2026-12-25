/** A car for sale against the one you drive, in the same power number the races use. Tuning counts on both sides. */
import { FLEET, type CarId } from '../car/fleet';
import { MAX_LEVEL, rating, spec, tuned, type Save, type Tune } from '../career';

const FULL: Tune = { engine: MAX_LEVEL, tyres: MAX_LEVEL, brakes: MAX_LEVEL, aero: MAX_LEVEL };
/** today: bought now, against yours as it stands. max: its power fully tuned. full: that, against yours fully tuned. */
export const compare = (s: Save, car: CarId): { today: number; max: number; full: number } => {
  const max = rating(tuned(FLEET[car].spec, FULL));
  return { today: rating(FLEET[car].spec) - rating(spec(s)), max, full: max - rating(tuned(FLEET[s.car].spec, FULL)) };
};
