/** Today's three tasks: short, drawn by the date so everyone has the same ones, each paying a small sum once. Nothing is lost by
 *  leaving one undone, and a new day brings three new ones. Counted on career, daily and weekly races, never on quick or online. */
import type { Feat, Save } from './career';
import type { Time } from './race/place';

export type TaskId = 'races' | 'win' | 'podium' | 'clean' | 'near' | 'launch' | 'night' | 'drift';
/** How much each needs, and what it pays. */
export const TASKS: Record<TaskId, { need: number; pay: number }> = {
  races: { need: 3, pay: 1_500 }, win: { need: 1, pay: 2_500 }, podium: { need: 2, pay: 2_000 }, clean: { need: 1, pay: 2_000 },
  near: { need: 6, pay: 1_500 }, launch: { need: 2, pay: 1_500 }, night: { need: 2, pay: 1_500 }, drift: { need: 1, pay: 2_000 },
};
const ORDER = Object.keys(TASKS) as TaskId[];
/** Fixed for a day: the same three on every phone. */
export const tasksFor = (day: string): TaskId[] => {
  let h = 2166136261; for (const ch of `tasks:${day}`) h = Math.imul(h ^ ch.charCodeAt(0), 16777619);
  const left = [...ORDER], out: TaskId[] = [];
  while (out.length < 3) { h = Math.imul(h ^ (h >>> 15), 2246822519) ^ (h >>> 13); out.push(left.splice((h >>> 0) % left.length, 1)[0]); }
  return out;
};
export interface Tasks { day: string; got: number[]; paid: boolean[] }
/** Today's progress, fresh when the day has changed. */
export const today = (s: Save, day: string): Tasks => (s.tasks?.day === day ? s.tasks : { day, got: [0, 0, 0], paid: [false, false, false] });
/** What one finished race adds to a task. */
const adds = (id: TaskId, f: Feat, time: Time): number => {
  const done = f.place >= 1 && f.place <= 8, isSolo = (m: Feat['mode']): boolean => m === 'time' || m === 'drift'; // as in career.ts, kept here so the two files do not import each other
  switch (id) {
    case 'races': return done ? 1 : 0;
    case 'win': return f.place === 1 && !isSolo(f.mode) ? 1 : 0;
    case 'podium': return f.place <= 3 && !isSolo(f.mode) ? 1 : 0;
    case 'clean': return done && f.wallHits === 0 && f.mode !== 'drift' ? 1 : 0;
    case 'near': return f.near;
    case 'launch': return f.launch ? 1 : 0;
    case 'night': return done && time === 'night' ? 1 : 0;
    case 'drift': return f.mode === 'drift' && f.place <= 3 ? 1 : 0;
  }
};
/** Counts one race and pays what it finishes; returns the tasks it finished, with their pay. */
export const countTasks = (s: Save, day: string, f: Feat, time: Time): { id: TaskId; pay: number }[] => {
  const t = today(s, day), ids = tasksFor(day), out: { id: TaskId; pay: number }[] = [];
  ids.forEach((id, i) => {
    if (t.paid[i]) return;
    t.got[i] = Math.min(TASKS[id].need, t.got[i] + adds(id, f, time));
    if (t.got[i] >= TASKS[id].need) { t.paid[i] = true; s.money += TASKS[id].pay; out.push({ id, pay: TASKS[id].pay }); }
  });
  s.tasks = t; return out;
};
/** A stored record, made safe: a damaged one starts the day again. */
export const readTasks = (raw: unknown): Tasks | undefined => {
  const o = raw && typeof raw === 'object' ? (raw as Record<string, unknown>) : {};
  if (typeof o.day !== 'string' || !/^\d{4}-\d\d-\d\d$/.test(o.day) || !Array.isArray(o.got) || !Array.isArray(o.paid)) return undefined;
  const got = [0, 1, 2].map(i => { const n = (o.got as unknown[])[i]; return typeof n === 'number' && Number.isFinite(n) ? Math.min(99, Math.max(0, Math.floor(n))) : 0; });
  return { day: o.day, got, paid: [0, 1, 2].map(i => (o.paid as unknown[])[i] === true) };
};
