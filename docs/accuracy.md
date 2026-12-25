# Lunar phase accuracy

Across all 148 principal phases in 2025–2027, the model's mean absolute
timing error was **9.914 minutes** and its maximum was **30.312 minutes**.
These results cover the four principal angles only. We haven't measured
accuracy outside these years or the timing of intermediate emoji changes.

The display rounds the Moon's longitude relative to the Sun to the nearest
45°, with ties going to the next phase. Thus 🌕 covers 157.5° up to but
excluding 202.5°, typically several days. The astronomical full moon is
the instant the angle reaches 180°. A scheduled update can lag a display
change by the time until the next successful run.

## Model and coefficients

`src/moon_phase.lua` implements the coefficients supplied in `PLAN.md`,
section A, without fitting them to the test data. For the underlying series,
see Jean Meeus, *Astronomical Algorithms*, 2nd ed. (1998), chapters 25
and 47. The six angles use the constant and linear parts of the J2000
mean elements, with rates expressed per day (36,525 days per Julian
century). The lunar corrections correspond to the first six longitude
terms of Table 47.A, rounded to 0.001°; the solar corrections approximate
the first two terms of the equation of center at J2000. The plan supplies
the exact decimal values used here, including small differences from
rounding the published rates directly.

The model drops higher powers of time, smaller periodic terms and changes
in correction amplitudes. It uses Unix seconds divided by 86,400 minus
10,957.5 for days since J2000, approximating dynamical time with UTC.
This is a status display, unsuitable for precise astronomical predictions.

## Reference data and reuse

Source: U.S. Naval Observatory, Astronomical Applications Department,
Phases of the Moon, API 4.0.1, retrieved 2026-12-25:
[2025](https://aa.usno.navy.mil/api/moon/phases/year?year=2025) (49),
[2026](https://aa.usno.navy.mil/api/moon/phases/year?year=2026) (50),
[2027](https://aa.usno.navy.mil/api/moon/phases/year?year=2027) (49).
The [USNO notice, item 2](https://aa.usno.navy.mil/about/PrivacyNotice)
permits copying and distribution unless otherwise specified and requests
credit. The annual responses had no separate restriction. Only factual
event data are included.

`tests/fixtures/astronomy/usno-2025-2027.txt` contains one row per
`phasedata` entry in chronological order. The first column converts the
published Universal Time date and minute to Unix seconds, treating UT as
UTC with seconds set to zero. The second uses the
[USNO longitude definitions](https://aa.usno.navy.mil/faq/moon_phases):
New Moon 0°, First Quarter 90°, Full Moon 180°, Last Quarter 270°.

## Reproduce offline

```sh
TZ=UTC lua5.4 -E tests/run.lua tests/test_moon_phase.lua
TZ=America/New_York lua5.4 -E tests/run.lua tests/test_moon_phase.lua
```

For each event the test brackets the crossing within one day on either
side and bisects until the interval is under 0.001 seconds. Wrapping the
signed difference into [−180°, 180°) keeps it continuous through new moon.
The test checks the unrounded mean absolute error against 15 minutes and
the maximum against 45 minutes, both strict upper limits. Separate checks
exercise each emoji boundary just below, at and above the transition,
including negative angles and wraparound.
