# Lunar phase accuracy

Across 148 principal phases in 2025–2027, MoonMood's timing error averaged
**9.914 minutes** in absolute terms and peaked at **30.312 minutes**.
We haven't measured other years or the timing of emoji changes.

Each emoji covers 45° of lunar longitude relative to the Sun. 🌕 lasts
several days, from 157.5° up to 202.5° (exclusive). The astronomical
full moon occurs at 180°.

## Model

The [Lua calculator](../src/moon_phase.lua) uses linear J2000 angles,
six lunar longitude corrections and two solar corrections. It approximates
dynamical time with UTC. See Jean Meeus, *Astronomical Algorithms*,
2nd ed. (1998), chapters 25 and 47, especially Table 47.A.

## Reproduce offline

```sh
TZ=UTC lua5.4 -E tests/run.lua tests/test_moon_phase.lua
TZ=America/New_York lua5.4 -E tests/run.lua tests/test_moon_phase.lua
```

The test finds each 0°, 90°, 180° and 270° crossing by bisection. Mean
absolute error must stay below 15 minutes and maximum error below 45.

The [fixture](../tests/fixtures/astronomy/usno-2025-2027.txt) uses U.S. Naval
Observatory phase times for [2025](https://aa.usno.navy.mil/api/moon/phases/year?year=2025),
[2026](https://aa.usno.navy.mil/api/moon/phases/year?year=2026) and
[2027](https://aa.usno.navy.mil/api/moon/phases/year?year=2027), retrieved
2026-12-25 (API 4.0.1). Each row pairs Unix seconds (UT treated as UTC)
with the [phase angle](https://aa.usno.navy.mil/faq/moon_phases).
See [USNO reuse terms, item 2](https://aa.usno.navy.mil/about/PrivacyNotice).
