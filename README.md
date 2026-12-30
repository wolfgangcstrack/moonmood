# MoonMood

Let the moon set your status. 🌑 🌒 🌓 🌔 🌕 🌖 🌗 🌘

Check the moon phase in your terminal or sync its emoji to your GitHub status.

![A lunar cycle with drifting wisps and twinkling stars in dark mode above light mode. Both panels show the phase name, cycle progress, angle, illumination, and time to the next full moon.](moonmood.svg)

## Check the phase

Run offline with Lua 5.4 or 5.5:

```sh
./moonmood                   # Emoji
./moonmood --text            # Phase name
./moonmood --ascii           # Moon and estimated illumination
./moonmood --animate         # Watch one lunar cycle
./moonmood --svg > moon.svg  # Export for light and dark mode
./moonmood --calendar        # Current month in UTC
./moonmood --next full       # Next full moon in UTC
```

Add `--at 1700000000` to use a Unix timestamp instead of the current time.
Try `./moonmood --svg --width 1014 > moon.svg` for a wide starfield.

Add `--clouds wisps` or `--clouds passing` to `--ascii`, `--animate`, or
`--svg` for thin wisps or larger clouds. Clouds are off by default.

## Sync your status

Set `MOON_TOKEN` to your GitHub token, then preview with `./moonmood sync github`.
Add `--apply` to update. Sync needs a POSIX shell and curl 8.3+.

MoonMood keeps your text and skips temporary, busy, or organization-only statuses.

[CLI guide](docs/cli.md) · [Tokens and scheduling](docs/deployment.md) · [Accuracy](docs/accuracy.md)
