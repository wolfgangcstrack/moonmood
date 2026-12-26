# MoonMood rollout

GitHub sync runs every six hours in a private runner. It uses a tested
copy of MoonMood. Refresh that copy explicitly when deploying changes.

## Next steps

- Verify a scheduled emoji change and confirm the GitHub status text survives.
- Before enabling Slack, get approval and test authentication, emoji-only
  display and manual status protection. Check workspace token rotation rules.
- Keep both repositories private. Choose a license and get approval before
  publishing MoonMood. Keep the runner and its secrets private.
- Revisit Discord only if it offers an official personal status API.
  [Discord prohibits self-bots](https://support.discord.com/hc/en-us/articles/115002192352).

## Offline checks

```sh
lua5.4 -E tests/run.lua
lua5.5 -E tests/run.lua
bash tests/test_action.sh
```

The action test needs Ruby and Lua 5.4. It uses simulated profiles.
See [accuracy](docs/accuracy.md) and [deployment](docs/deployment.md).
