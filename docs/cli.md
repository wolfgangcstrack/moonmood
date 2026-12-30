# MoonMood CLI

Run the [quick start commands](../README.md#check-the-phase) from the repo
root. If Lua is installed as `lua5.4`, use `lua5.4 -E moonmood` in place of `./moonmood`.

## Dates and predictions

Use `--at` with a Unix timestamp to pick a starting time:

```sh
./moonmood --next full --at 1700000000  # 2023-11-27T09:19:44Z
```

`--next full` finds the first predicted 180° crossing strictly after now
or `--at`. Estimates were within 45 minutes of USNO full moon times in
the [2025–2100 fixtures](accuracy.md).

`--calendar` shows each day's phase at noon UTC, with weeks starting on
Sunday. Try `./moonmood --calendar --at 1706745600` for February 2024.

## Terminal display

`--ascii` draws a 48-column, 24-row moon from the phase angle. The lit
side grows on the right when waxing and shrinks on the left when waning.
Try `--ascii --at 1700000000` for a thin crescent.

`--animate` starts at the current phase (or `--at`) and returns to it in
about seven seconds. Press Ctrl-C to stop early. It uses `stty` and fractional
`sleep` in an ANSI terminal at least 48 columns by 25 rows. Smaller terminals,
`TERM=dumb`, and redirected output get one `--ascii` snapshot.

On light terminals, dense characters draw the shadow. MoonMood uses this
shading when `COLORFGBG` reports background 7 or 15 and assumes a dark
background otherwise. To override it, use `MOONMOOD_THEME=light ./moonmood --ascii`
or set `MOONMOOD_THEME=dark`. Both `--ascii` and `--animate` use this setting.

## SVG export

`--svg` includes two transparent ASCII renderings in one image. On light
backgrounds, dense characters mark the shadow. In dark mode, they mark
the lit side. The browser switches between them as the color scheme changes.
Both turn copper during [total lunar eclipses in 2025–2035](accuracy.md#total-lunar-eclipses).

The star pattern shifts left with the render time, repeating every 27.32 days
(one sidereal month). The stars are decorative. Their positions stay fixed
within each image, and some twinkle unless you prefer reduced motion or
your viewer lacks CSS animation support.

A centered caption adapts to the theme and shows the phase name,
estimated illumination, whether the moon is waxing or waning, and time
until the next full moon. The countdown reflects the time the image was rendered.

Use `./moonmood --svg --at 1700000000 > moon.svg` for a repeatable image.
The timestamp stays out of the SVG.

## Offline checks

```sh
lua5.4 -E tests/run.lua
lua5.5 -E tests/run.lua
bash tests/test_action.sh
```

The action test uses simulated profiles and requires Ruby and Lua 5.4.
