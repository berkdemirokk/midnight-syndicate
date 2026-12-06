# Wave 8 environment: facade depth on Galata, Maslak and city_01 street rows

The wave 7 facade-depth improvement (string courses, balconies, bay windows, per-house setback and height
variation) was opt-in per track group and only enabled for Bogaz. This change enables it on:

- `istanbul_galata`: market row, bank street and wooden rows
- `istanbul_maslak`: mid-rise street rows (the 66 m tower group stays plain — towers have no shop string courses)
- `city_01`: street rows (this set feeds Taksim, Nisantasi, Dolapdere and Yildirim)

## Captures (same race timestamps, RTX 5060 Ti, phone profile off, High preset)

| view | before | after |
|---|---|---|
| Galata night | `galata_night_before.png` | `galata_night_after.png` |
| Galata day | `galata_day_before.png` | `galata_day_after.png` |
| city_01 night | `city_01/city_night_before.png` | `city_01/city_night_after.png` |
| city_01 day | `city_01/city_day_before.png` | `city_01/city_day_after.png` |

After: deeper window reveals, stone string courses, balcony and bay-window relief. No new geometry on the
shop band beyond the depth details; the storefront LOD from wave 7 already applies to every district that
uses PhotoFronts.

## Known limits

- Judged by eye on the captures; no golden re-baseline was done for Galata or city_01.
- The city_01 night before/after pair shares a race timestamp; the difference is subtle at night but the
  same depth pass applies.
