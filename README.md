# MoonMood

Let the moon set your status.

🌑 🌒 🌓 🌔 🌕 🌖 🌗 🌘

MoonMood shows the current lunar phase in your terminal or syncs its emoji
to your GitHub or Slack status. It's written in Lua, Portuguese for *moon*.
The calculator works offline with Lua 5.4
or 5.5. It estimates the Moon's position relative to the Sun and divides
the orbit into eight equal angles. Each icon lasts several days.

```sh
./moonmood
./moonmood --emoji
./moonmood --text
./moonmood --both
./moonmood --at 1700000000
```

If your interpreter is named `lua5.4`, use `lua5.4 -E moonmood` instead.
The CLI prints just the emoji by default (`--emoji`). Use `--text` for
the phase name alone or `--both` for the emoji and name. All work with `--at`.

`--at` takes integer Unix seconds. For the math and reference data, see
[Accuracy](docs/accuracy.md). To reuse just the calculator, copy
`src/moon_phase.lua` into your Lua module path:

```lua
local phase = require("moon_phase").at(os.time())
print(phase.id, phase.degrees, phase.name, phase.emoji)
```

IDs start at zero for new moon and follow the icons above. `degrees` is
the difference in ecliptic longitude, wrapped to `[0, 360)`.

## Profile updates

Live account verification is pending. GitHub's minimum token permissions
and Slack's handling of a blank status message still need testing.
The [deployment guide](docs/deployment.md) covers the composite action
and the [private workflow example](examples/private-workflow.yml).
The example starts with manual previews. CI uses synthetic profiles.

Sync requires a POSIX shell, curl 8.3+ and a platform-specific `MOON_TOKEN`
in the process environment. Use a trusted checkout and inject one secret
at a time from a secret manager. Unset `MOON_TOKEN` after use. The CLI
rejects recognizable tokens for the other service, but cannot identify
every token format. Keep tokens out of arguments and files.
Each preview contacts the selected service and reads your current status.

```sh
# With the GitHub credential only:
./moonmood sync github

# With the Slack user credential only:
./moonmood sync slack
```

Append `--apply` to authorize an update. Sync always uses the current
time. GitHub sync replaces any existing emoji and keeps the status text,
including spaces. Slack sync skips statuses with text or non-moon emoji.
The CLI reports:

- `would_update`: the current emoji is missing or different and can be updated.
- `unchanged`: the right moon is already there.
- `protected`: the status expires, has restricted visibility or indicates
  limited availability. Slack also protects text and non-moon emoji.
- `changed`: the second read found a different status, so the write was skipped.
- `updated`: the service returned the expected moon.

GitHub's mutation replaces the status, so the tool sends the existing message
back with the new emoji. An edit after the second read can still be overwritten.
To keep a manual emoji, pause the corresponding workflow job and cancel active runs
before editing. Clearing a status makes it eligible again.

Exit code 0 means success or a deliberate skip, 2 means invalid arguments
or missing/malformed credentials, and 1 means an operational failure.
After `write_unverified`, check your profile and preview again before
retrying. If Slack rejects empty text, leave that job disabled.
For a suspected credential leak, stop the job and revoke the token.

## Offline checks

```sh
lua5.4 -E tests/run.lua
lua5.4 -E tests/run.lua tests/test_sync.lua
bash tests/test_action.sh
```

The transport uses [dkjson](vendor/dkjson.lua) for JSON. No credentials
are needed for the test suite.
