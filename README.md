# MoonMood

Let the moon set your status. 🌑 🌒 🌓 🌔 🌕 🌖 🌗 🌘

Check the moon phase in your terminal or sync its emoji to GitHub or Slack.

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

Set `MOON_TOKEN` for your service, then preview with `./moonmood sync github`
or `./moonmood sync slack`. Add `--apply` to update. Sync needs a POSIX shell
and curl 8.3+.

GitHub keeps your text and skips temporary, busy, or organization-only statuses.
Slack also skips statuses with text or a non-moon emoji. Slack sync hasn't
been tested on a live account yet.

[CLI guide](docs/cli.md) · [Tokens and scheduling](docs/deployment.md) · [Accuracy](docs/accuracy.md)
