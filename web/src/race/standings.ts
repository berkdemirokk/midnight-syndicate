/** The finishing order of a race with rivals, for the result screen. No DOM, so it is tested. */
import type { CarSim, Race } from './sim';

export interface Standing {
  /** 1 to N */
  place: number; car: CarSim; /** index into race.cars, so names and models can be looked up */ index: number; me: boolean;
  /** race clock at the line, 0 while still racing */
  done: number;
  /** seconds behind the winner, 0 for the winner and while either is still racing */
  gap: number;
  /** knockout: which car out this was, 0 when not knocked out */
  out: number;
  /** still racing: a guess at its gap to the winner from the road left and its pace so far, 0 when it cannot be guessed */
  guess: number;
}

/** Everyone in race order: finishers by time, then those still racing by distance, then the knocked out, last out first. */
export function standings(race: Race): Standing[] {
  const total = race.laps * race.track.length, lead = race.order[0], clock = race.clock;
  return race.order.map((car, i) => {
    const index = race.cars.indexOf(car), done = car.out ? 0 : car.done, gap = done && lead.done && !lead.out ? Math.max(0, done - lead.done) : 0;
    // A car still running finishes about when its average pace so far says, which is fair on a two-lap street
    const run = car.progress(race.track), left = total - run, pace = clock > 2 && run > 50 ? run / clock : 0;
    const guess = !done && !car.out && lead.done && pace ? Math.max(0.1, clock + left / pace - lead.done) : 0;
    return { place: i + 1, car, index, me: car === race.player, done, gap, out: car.out, guess };
  });
}
