# Lunar phase accuracy

Across 3,760 principal phases in 2025–2100, the highest annual mean
absolute error was **10.551 minutes** (2035). The largest single error
was **30.507 minutes**. These figures don't measure emoji transition times.

Each emoji covers 45° of lunar longitude relative to the Sun. 🌕 lasts
several days, from 157.5° up to 202.5° (exclusive). The astronomical
full moon occurs at 180°.

## Total lunar eclipses

The SVG uses [ten offline intervals](../src/totality.lua) covering 2025–2035.
For each total eclipse in Fred Espenak’s NASA/GSFC catalogs for
[2021–2030](https://eclipse.gsfc.nasa.gov/LEdecade/LEdecade2021.html) and
[2031–2040](https://eclipse.gsfc.nasa.gov/LEdecade/LEdecade2031.html)
within that range, the date links to a map. Under **Eclipse Contacts**,
U2 starts totality (inclusive) and U3 ends it (exclusive). MoonMood treats
these predicted UT times as UTC. For example, on
[March 3, 2026](https://eclipse.gsfc.nasa.gov/LEplot/LEplot2001/LE2026Mar03T.pdf)
the moon turns copper red at 11:04:26 and returns to normal at 12:02:45.

The color follows global totality regardless of local visibility. Partial
and penumbral phases and dates outside coverage use the normal colors.
The caption still estimates illumination from phase alone, ignoring Earth’s
shadow.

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

The test finds each 0°, 90°, 180° and 270° crossing by bisection.
CI fails if any UTC year's mean absolute error reaches 15 minutes or
any single error reaches 45 minutes.

The [2025–2027](../tests/fixtures/astronomy/usno-2025-2027.txt) and
[2028–2100](../tests/fixtures/astronomy/usno-2028-2100.txt) fixtures use
[U.S. Naval Observatory annual phase times](https://aa.usno.navy.mil/api/moon/phases/year?year=2100)
retrieved 2026-12-25 (API 4.0.1). Each row pairs Unix seconds (UT treated as UTC)
with the [phase angle](https://aa.usno.navy.mil/faq/moon_phases).
See [USNO reuse terms, item 2](https://aa.usno.navy.mil/about/PrivacyNotice).
