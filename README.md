# MoonMood

Let the moon set your status. 🌑 🌒 🌓 🌔 🌕 🌖 🌗 🌘

Check the moon phase in your terminal or sync its emoji to your GitHub status.

![The eight moon phases in ASCII, with light mode on the left and dark mode on the right](moonmood.gif)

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

## Sync your status

Set `MOON_TOKEN` to your GitHub token, then preview with `./moonmood sync github`.
Add `--apply` to update. Sync needs a POSIX shell and curl 8.3+.

MoonMood keeps your text and skips temporary, busy, or organization-only statuses.

[CLI guide](docs/cli.md) · [Tokens and scheduling](docs/deployment.md) · [Accuracy](docs/accuracy.md)
