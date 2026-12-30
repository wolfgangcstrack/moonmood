# MoonMood

Let the moon set your status. 🌑 🌒 🌓 🌔 🌕 🌖 🌗 🌘

MoonMood shows the current moon phase in your terminal and can sync its
emoji to your GitHub or Slack status.

## Check the phase

Works offline with Lua 5.4 or 5.5.

```sh
./moonmood                         # Emoji only
./moonmood --text                  # Phase name only
./moonmood --ascii                 # Shaded moon and estimated illumination
./moonmood --animate               # Watch one lunar cycle
./moonmood --svg > moon.svg        # Save the current moon as an image
./moonmood --calendar              # Current UTC month
./moonmood --at 1700000000         # 🌑 (Unix seconds)
./moonmood --next full             # Next full moon in UTC
./moonmood --next full --at 1700000000  # 2023-11-27T09:19:44Z
```

`--next full` finds the first predicted 180° crossing strictly after now
or `--at`. Estimates were within 45 minutes of USNO full moon times in
the [2025–2100 fixtures](docs/accuracy.md).

`--calendar` shows each day's phase at noon UTC, with weeks starting on
Sunday. Try `./moonmood --calendar --at 1706745600` for February 2024.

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

`--svg` includes two transparent ASCII renderings in one image. On light
backgrounds, dense characters mark the shadow. In dark mode, they mark
the lit side. The browser switches between them as the color scheme changes.
Both turn copper during a total lunar eclipse.

A centered caption adapts to the theme and shows the phase name,
estimated illumination, whether the moon is waxing or waning, and time
until the next full moon. The countdown reflects the time the image was rendered.

Use `./moonmood --svg --at 1700000000 > moon.svg` for a repeatable image.
The timestamp stays out of the SVG.

![ASCII moons in light mode (left) and dark mode (right) cycle through all eight phases in sync, showing phase names, angles, and estimated illumination](moonmood.gif)

If Lua is installed as `lua5.4`, use `lua5.4 -E moonmood` in place of `./moonmood`.

## Sync your status

Sync requires a POSIX shell and curl 8.3+. Set `MOON_TOKEN` in the
environment with a token for the service you're using.

```sh
./moonmood sync github   # Preview
./moonmood sync slack    # Preview
```

Add `--apply` to update your status. GitHub sync replaces the emoji and
keeps your text. It skips temporary, busy, or organization-only statuses.
Slack sync also skips statuses with text or a non-moon emoji. Slack
hasn't been tested on a live account yet.

See the [deployment guide](docs/deployment.md) for token setup and scheduled
updates, or [how MoonMood calculates the phase](docs/accuracy.md) for accuracy details.

## Offline checks

```sh
lua5.4 -E tests/run.lua
lua5.5 -E tests/run.lua
bash tests/test_action.sh
```

The action test uses simulated profiles and requires Ruby and Lua 5.4.
