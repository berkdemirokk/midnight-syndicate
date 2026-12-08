# Taksim: no parked cars (2026-12-08, lane E report)

The city builder's kerb pass put parked cars just outside the corridor. On Istiklal that is the pavement, so a car
stood among the static crowd figures. Istiklal is a pedestrian street, so istanbul_taksim.tscn now sets
parked_car_count = 0, and test_detail_profile expects 0 for Taksim. With no parked cars there is no footprint for a
static figure to stand in. Lane E's walkers already avoid cars (fd121364).

All figures: High night at=1, RTX 5060 Ti desktop, lighting_valid true.

| Frame | Primitives | Draw calls |
|---|---|---|
| High night at=1 | 374,887 | 369 |
| Low phone night at=1 | 199,984 | 201 |

Before (7f63856b): 410,428 / 394.

Tests: test_detail_profile and the four Taksim test files pass, 24/24.
