#!/usr/bin/env python3
"""Career economy simulator for MIDNIGHT SYNDICATE.

Reads the real numbers from the GDScript sources (events, car prices, upgrade costs, reward tables) and plays
one career for a player who earns 2 stars on average: every event is played once in ladder order, the player
buys the car each level needs as soon as cash and rep allow, and when stuck replays the best-paying event so far.
Prints the before/after table used in docs/design/ECONOMY_2026-11-28.md.

  py -3.10 tools/economy_sim.py                             # the numbers in the sources, both player types
  py -3.10 tools/economy_sim.py --table 1000,600,300,100    # what-if reward table, sources unchanged

Pacing rules it mirrors (game_state.gd): cash pay = table * mult ** CASH_MULT_POWER; a replay of a 3-starred event
pays REPLAY_PAY; every owned district adds DISTRICT_INCOME of the race pay; upgrade level n -> n+1 costs
base * (n + 1) ** UPGRADE_COST_POWER. Two players: "1st" wins every race; "2nd-4th" finishes 2nd, 3rd and 4th in turn.

Assumptions (the owner may change them): stars 3/2/1 at 25/50/25 percent; a 2-star position finish pays the mean
of 2nd and 3rd; a 1-star position finish is 4th. A level needs a car at least LEVEL_NEED_PRICE[level] (the
starter for level 1).
"""
import argparse
import math
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAME = os.path.join(ROOT, "game")
P3, P2, P1 = 0.25, 0.50, 0.25  # share of 3-, 2- and 1-star results
LEVEL_NEED_PRICE = {1: 0, 2: 4000, 3: 14000, 4: 28000}  # level 4: a sport-tier car (Sovereign 28,000 after the price rebalance)
MAX_REPLAYS = 5000


def read(rel):
    with open(os.path.join(GAME, rel), encoding="utf-8") as f:
        return f.read()


def ints(text):
    return [int(v) for v in re.findall(r"-?\d+", text)]


def parse_events():
    out = []
    for m in re.finditer(r"^\s*\{\"id\": \"([^\"]+)\"(.*)\},\s*$", read("race/events.gd"), re.M):
        body = m.group(2)
        cls = re.search(r"\"cls\": \"(\w+)\"", body)
        out.append({
            "id": m.group(1),
            "mult": float(re.search(r"\"mult\": ([\d.]+)", body).group(1)),
            "level": int(re.search(r"\"level\": (\d+)", body).group(1)),
            "open": "\"open\": true" in body,
            "boss": "\"boss\": true" in body,
            "pos": "\"star_times\"" not in body and "\"star_scores\"" not in body,
            "cls": cls.group(1) if cls else "",
        })
    return out


def parse_cars():
    src = read("vehicles/car_catalog.gd").split("const LEGACY_CARS", 1)[0]
    cars = []
    pattern = r"\{\"id\": \"([^\"]+)\", \"class\": \"([^\"]+)\", \"price\": (\d+), \"rep\": (\d+)([^}]*)\}"
    for m in re.finditer(pattern, src, re.S):
        cars.append({"id": m.group(1), "class": m.group(2), "price": int(m.group(3)), "rep": int(m.group(4)),
                     "starter": m.group(1) == "noctra_sable"})
    return cars


def parse_game_state():
    src = read("core/game_state.gd")
    up = re.search(r"UPGRADE_BASE_COST: Dictionary = \{([^}]*)\}", src).group(1)
    num = lambda name: float(re.search(name + r": float = ([\d.]+)", src).group(1))
    return {
        "cash": ints(re.search(r"STARTER_CASH: int = (\d+)", src).group(1))[0],
        "first_bonus": ints(re.search(r"FIRST_RACE_BONUS: int = (\d+)", src).group(1))[0],
        "reward_cash": ints(re.search(r"REWARD_CASH: PackedInt32Array = \[([^\]]*)\]", src).group(1)),
        "reward_rep": ints(re.search(r"REWARD_REP: PackedInt32Array = \[([^\]]*)\]", src).group(1)),
        "upgrade_base": {k: int(v) for k, v in re.findall(r"\"(\w+)\": (\d+)", up)},
        "max_level": ints(re.search(r"MAX_UPGRADE_LEVEL: int = (\d+)", src).group(1))[0],
        "power": num("CASH_MULT_POWER"), "replay": num("REPLAY_PAY"), "district": num("DISTRICT_INCOME"),
        "up_power": num("UPGRADE_COST_POWER"),
    }


def upgrade_cost(gs, part, level):
    return int(round(gs["upgrade_base"][part] * (level + 1) ** gs["up_power"] / 10.0)) * 10


def upgrades_total(gs):
    return sum(upgrade_cost(gs, p, l) for p in gs["upgrade_base"] for l in range(gs["max_level"]))


def race_pay(ev, pos, table, rep_table, gs):
    """(cash, rep) of one race at finishing position pos (1-4); time and drift events pay by star tier."""
    if ev["pos"]:
        i = min(pos, 4) - 1
    else:
        i = min(pos, 3) - 1  # 1st = 3 stars, 2nd = 2 stars, 3rd and 4th = 1 star
    return table[i] * ev["mult"] ** gs["power"], rep_table[i] * ev["mult"]


def play(kind, table=None):
    """One career for a '1st' or '2nd-4th' player. Returns the race number of each car purchase and the stalls."""
    events, cars, gs = parse_events(), parse_cars(), parse_game_state()
    table = table or gs["reward_cash"]
    rep_table = gs["reward_rep"]
    cash, rep = float(gs["cash"]) + gs["first_bonus"], 0.0
    owned = {c["id"] for c in cars if c["starter"]}
    levels = {}  # upgrade levels bought, per car and part
    upg = []
    districts, races, cleared, bought = 0, 0, {}, []
    best = None
    stall = 0
    boss_n = 0
    cycle = [2, 3, 4]
    pay = [0.0]

    def income(ev, pos, first):
        c, r = race_pay(ev, pos, table, rep_table, gs)
        if not first and cleared.get(ev["id"]) == 3:
            c *= gs["replay"]
        return c * (1.0 + gs["district"] * districts), r

    last_buy = [0]
    gaps = []

    def note(n):
        gaps.append(n - last_buy[0])
        last_buy[0] = n

    collecting = [False]
    saving = [False]  # a car the next event needs is being saved for: no pocket-money upgrades meanwhile

    def spend(pay=0.0):
        nonlocal cash
        again = True
        while again:
            again = False
            top_price = max(c["price"] for c in cars if c["id"] in owned)
            # on the ladder the player buys only a car dearer than his best (progress); after it he collects the rest
            want = [c for c in cars if c["id"] not in owned and c["rep"] <= rep and c["price"] <= cash
                    and (collecting[0] or c["price"] > top_price)]
            if want:  # best buyable car first: the dearest the wallet allows
                c = max(want, key=lambda x: x["price"])
                cash -= c["price"]
                owned.add(c["id"])
                bought.append((races, c["id"], c["price"]))
                note(races)
                again = True
        # pocket money: an upgrade of the dearest owned car that costs at most 25% of this race's pay
        top = max((c for c in cars if c["id"] in owned), key=lambda c: c["price"])["id"]
        lv = levels.setdefault(top, {p: 0 for p in gs["upgrade_base"]})
        while not saving[0]:
            opts = [(upgrade_cost(gs, p, l), p) for p, l in lv.items() if l < gs["max_level"]]
            if not opts:
                break
            cost, part = min(opts)
            if cost > cash or cost > 0.25 * pay:
                break
            cash -= cost
            lv[part] += 1
            upg.append((races, top, part, cost))
            note(races)

    wait = [0]

    def watch():
        """Races until the cheapest next purchase (a car whose rep gate is met, or a part of the dearest owned car)."""
        top = max((c for c in cars if c["id"] in owned), key=lambda c: c["price"])["id"]
        lv = levels.setdefault(top, {p: 0 for p in gs["upgrade_base"]})
        costs = [upgrade_cost(gs, p, l) for p, l in lv.items() if l < gs["max_level"]]
        costs += [c["price"] for c in cars if c["id"] not in owned and c["rep"] <= rep]
        if costs and pay[0] > 0:
            wait[0] = max(wait[0], math.ceil(max(0.0, min(costs) - cash) / pay[0]))

    def one(ev, first):
        nonlocal cash, rep, races, districts, boss_n
        pos = 1 if kind == "1st" else cycle[races % 3]
        c, r = income(ev, pos, first)
        cash, rep, races = cash + c, rep + r, races + 1
        pay[0] = c
        stars = 3 if pos == 1 else (2 if pos <= 3 else 1)
        if first or stars > cleared.get(ev["id"], 0):
            cleared[ev["id"]] = max(stars, cleared.get(ev["id"], 0))
        if kind == "1st" and ev.get("boss"):
            districts = min(districts + 1, 9)
        spend(pay[0])
        watch()
        return c

    for ev in events:
        need = LEVEL_NEED_PRICE.get(ev["level"], 0)
        spend(pay[0])
        if need > 0 and not any(c["id"] in owned and c["price"] >= need for c in cars):
            target = min((c for c in cars if not c["starter"] and c["price"] >= need and c["id"] not in owned),
                         key=lambda c: c["price"])
            n = 0
            saving[0] = True
            while cash < target["price"] or rep < target["rep"]:
                if best is None or n > MAX_REPLAYS:
                    raise RuntimeError("stuck before %s" % ev["id"])
                one(best, False)
                n += 1
                stall = max(stall, n)
            saving[0] = False
            spend(pay[0])
        one(ev, True)
        if best is None or race_pay(ev, 1 if kind == "1st" else 2, table, rep_table, gs)[0] > race_pay(best, 1 if kind == "1st" else 2, table, rep_table, gs)[0]:
            best = ev
        spend(pay[0])
    ladder_races = races
    collecting[0] = True
    # after the ladder: replay the best event until every car is owned
    n = 0
    while len(owned) < len(cars) and n < MAX_REPLAYS:
        one(best, False)
        spend(pay[0])
        n += 1
    return {"upgrades": len(upg), "max_gap": wait[0], "rep": rep, "kind": kind, "ladder_races": ladder_races, "all_cars_race": races if len(owned) == len(cars) else None,
            "bought": bought, "districts": districts, "max_replay_run": stall, "cash_left": cash}


def tiers(kind):
    """Race number at which each car could first be bought if the player saved everything (no other spending)."""
    events, cars, gs = parse_events(), parse_cars(), parse_game_state()
    cash, rep = float(gs["cash"]) + gs["first_bonus"], 0.0
    out = {}
    districts, cleared, races = 0, {}, 0
    best = None
    for ev in events:
        pos = 1 if kind == "1st" else [2, 3, 4][races % 3]
        c, r = race_pay(ev, pos, gs["reward_cash"], gs["reward_rep"], gs)
        cash += c * (1 + gs["district"] * districts)
        rep += r
        races += 1
        if kind == "1st" and ev.get("boss"):
            districts = min(districts + 1, 9)
        for car in cars:
            if car["id"] not in out and cash >= car["price"] and rep >= car["rep"]:
                out[car["id"]] = races
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--table", help="reward cash table to test, e.g. 1000,600,300,100")
    args = ap.parse_args()
    table = [int(v) for v in args.table.split(",")] if args.table else None
    gs = parse_game_state()
    cars = parse_cars()
    events = parse_events()
    three = sum(ev["mult"] ** gs["power"] * (table or gs["reward_cash"])[0] for ev in events)
    allcost = sum(c["price"] for c in cars) + upgrades_total(gs) * len(cars)
    print("events %d, cars %d, cars cost %d, one car's upgrades %d, everything %d, 3-star career pays %d (ratio %.2f)" % (
        len(events), len(cars), sum(c["price"] for c in cars), upgrades_total(gs), allcost, three, allcost / three))
    for kind in ("1st", "2nd-4th"):
        r = play(kind, table)
        t = tiers(kind)
        print("\n== %s player: ladder %d races, every car owned at race %s, districts %d, longest forced replay run %d, upgrades %d, longest wait for the next purchase %d races, rep %d" % (
            kind, r["ladder_races"], r["all_cars_race"], r["districts"], r["max_replay_run"], r["upgrades"], r["max_gap"], r["rep"]))
        print("   first race at which each car is buyable (saving everything):")
        for c in sorted(cars, key=lambda c: c["price"]):
            print("     %-18s %-8s %7d rep %5d  race %s" % (c["id"], c["class"], c["price"], c["rep"], t.get(c["id"])))
        print("   purchases in order (race, car, price): " + ", ".join("%d:%s" % (b[0], b[1]) for b in r["bought"]))


if __name__ == "__main__":
    main()
