/** Everything that is synthesised, by name, so a worker can be asked for it. */
import { citySound, type CitySound } from './city';
import { cueSound, type CueName } from './cues';
import { tuneLoop, type Tune } from './music';
import { engineLoop, hitSound, noiseLoop, type Engine, type Hit, type Noise } from './synth';

export type Job = ['engine', Engine, number, boolean] | ['hit', Hit] | ['cue', CueName] | ['noise', Noise] | ['city', CitySound] | ['tune', Tune, number];
export interface Made { data: Float32Array; rpm?: number }
export const render = (j: Job): Made =>
  j[0] === 'engine' ? engineLoop(j[1], j[2], j[3]) : { data: j[0] === 'hit' ? hitSound(j[1]) : j[0] === 'cue' ? cueSound(j[1]) : j[0] === 'noise' ? noiseLoop(j[1]) : j[0] === 'city' ? citySound(j[1]) : tuneLoop(j[1], j[2]) };
