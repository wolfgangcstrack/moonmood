# Moon Phase Status: implementation and swarm handoff

V1 updates a personal GitHub or Slack status with the current moon emoji. Each platform works independently. A private GitHub Actions workflow runs every six hours, even when the owner's laptop is off. The reusable Lua code and composite action can be public.

Implementation authorized in a private repository. Public visibility, live profile tests and scheduling require separate approval. The launch prompt below describes the offline agents' scope.

## Swarm launch prompt

> Read PLAN.md. Coordinate the offline implementation of V1. Complete the coordinator setup first, then launch agents A through E in parallel with the shared contracts and file ownership below. Give each agent the project path and its own acceptance tests. Integrate their changes, run the offline checks, then assign an independent read-only review. Fix and retest findings. Report files changed, checks run, measured accuracy and unresolved gates. Stop before any authenticated requests, repository creation, push, publication, scheduling or live status changes. Use synthetic credentials only. Do not ask for tokens in chat.

## Coordinator: settle shared contracts first

Tests return `function(root)` where root ends in `/`. Use `require("fake")(responses, null)` for queued response objects or error code strings. `transport.null` is the sentinel. `require("dkjson")` resolves to `vendor/dkjson.lua`. Use `request("slack_read", nil)`. Phase names use title case. Missing or invalid credentials exit 2.

Work in one directory with disjoint file ownership. The coordinator owns `moon.lua`, `src/sync.lua`, `tests/run.lua`, `tests/test_sync.lua`, `tests/test_cli.lua`, `.gitignore`, `README.md` and integration changes. Ignore local secrets and temporary output. Keep this plan available to every agent. Record any interface change centrally before consumers adopt it.

1. Create the directories, an assertion-based test runner that accepts a test file or the full suite, and a fake transport that records calls in memory. Test files return functions. Resolve module paths from the script directory. Run source with `lua5.4 -E` and test compatibility with Lua 5.5.
2. Freeze these Lua interfaces. Use zero-based phase IDs externally and `id + 1` for Lua array lookups. Errors are fixed short codes, never raw exceptions or response bodies.
   - `moon_phase.at(unix_seconds)` returns `{id, degrees, name, emoji}`. `moon_phase.classify(degrees)` returns the ID. IDs 0–7: 🌑 new, 🌒 waxing crescent, 🌓 first quarter, 🌔 waxing gibbous, 🌕 full, 🌖 waning gibbous, 🌗 last quarter, 🌘 waning crescent.
   - `transport.request(operation, payload)` returns a decoded response table or `nil, code`. Allowed operations: `github_read`, `github_write`, `slack_read`, `slack_write`. The transport owns JSON, endpoint selection and authentication. Expose an explicit JSON null sentinel. Inject this interface into each adapter.
   - `adapter.read(transport)` returns an empty, moon, other (GitHub only) or protected state, or `nil, code`. Compare both emoji and message between GitHub reads. `adapter.write(transport, phase, state)` returns `true` only after verifying the returned status, otherwise `nil, code`.
3. Implement the CLI. No arguments prints today's emoji offline. `--text` prints the name and `--both` prints both. `--at <unix-seconds>` supports reproducible offline previews. `sync github` or `sync slack` reads and previews by default. Require `--apply` for writes. Reject date overrides in sync mode, unknown inputs and missing credentials. Exit 0 for success or intentional skips, 2 for invalid use, 1 for operational failure. Print only the platform, desired phase and a fixed outcome code in sync mode.

### Status policy shared by both adapters

GitHub replaces any emoji on a permanent public status and preserves the message. Slack only updates empty statuses or permanent text-free moons. Skip temporary statuses, limited availability and restricted visibility. Reject malformed or incomplete reads. An explicit null status can mean empty only when the platform confirms a successful read.

Skip matching phases. Before writing, read again and abort if eligibility or the observed phase changed. A manual edit between the final read and write can still race. A manually chosen permanent moon is indistinguishable from ours without storage. Document both limitations and how to pause one platform. Clearing a status lets the moon return on the next run.

## Parallel work

### A. Lunar engine

Own `src/moon_phase.lua`, `tests/test_moon_phase.lua`, `tests/fixtures/astronomy/` and `docs/accuracy.md`.

- Use Unix seconds directly. Compute days since J2000 as `seconds / 86400 - 10957.5`. Keep degrees internally and convert to radians at trig calls. Avoid local calendar conversions.
- Implement the following preliminary low-precision model independently in Lua. `d` is days since J2000; `s(x)` is sine in degrees. Treat UTC as an approximation for this display. Document the model's tested range and coefficient provenance before release.

```text
L = 218.31645 + 13.17639648 d
S = 280.46646 +  0.98564736 d
M = 357.52911 +  0.98560028 d
P = 134.96340 + 13.06499295 d
D = 297.85019 + 12.19074912 d
F =  93.27210 + 13.22935024 d
moon = L + 6.289 s(P) + 1.274 s(2D-P) + 0.658 s(2D)
         + 0.214 s(2P) - 0.186 s(M) - 0.114 s(2F)
sun  = S + 1.915 s(M) + 0.020 s(2M)
degrees = (moon - sun) % 360
id = floor((degrees + 22.5) / 45) % 8
```

- Check every boundary just below, at and above it, including 337.5°, negative angles and wraparound. Repeat timestamp tests in UTC and a DST-observing time zone. The eight sectors are a display choice. A full moon emoji lasts several days.
- Capture factual [USNO phase times](https://aa.usno.navy.mil/api/moon/phases/year?year=2026) for 2025–2027, with attribution and retrieval dates. Confirm redistribution terms before publishing fixtures. Tests run offline. Find the nearest crossing of each [principal angle](https://aa.usno.navy.mil/faq/moon_phases) by bisection around the reference time, using signed wrapped angular error. Report mean absolute and maximum time error across all 148 events. A preliminary non-Lua experiment averaged about 10 minutes and peaked at 31 minutes rounded up. Proposed acceptance: mean under 15 minutes, maximum under 45. Test emoji boundaries separately. Report discrepancies before changing thresholds.

### B. HTTPS and JSON

Own `src/transport.lua`, `vendor/`, `tests/test_transport.lua` and `tests/fixtures/transport/`. Provide the transport interface and null handling to C and D early.

- Vendor a reviewed [dkjson](https://dkolf.de/dkjson-lua/) source release with license, version, origin and checksum. Test null, empty objects, Unicode and escaped text. Reject malformed or trailing data.
- Require curl 8.3+ for [environment variable expansion](https://curl.se/docs/manpage.html#--variable). Use fixed commands, `--disable` first to ignore curl configuration, HTTPS only, default certificate and hostname verification, no redirects, 5-second connect and 20-second total timeouts. Use `--variable %MOON_TOKEN` and `--expand-header 'Authorization: Bearer {{MOON_TOKEN}}'`. Each job supplies only its own token. Reject missing or multiline tokens. Do not expand secrets or profile data through the shell.
- Map operations to fixed URLs: POST `https://api.github.com/graphql`, GET `https://slack.com/api/users.profile.get`, POST `https://slack.com/api/users.profile.set`. Set JSON content type for POST and a fixed User-Agent. Use a private temporary directory with restrictive permissions and fixed filenames for payloads if needed. Clean up on success and failure. Do not log any payloads.
- Check process exit, HTTP status and JSON separately. Fail closed on throttling, timeouts or uncertain writes. Let the next scheduled run re-read before retrying. No automatic write retries.
- Exercise the real subprocess boundary with a fake curl executable. Confirm secrets stay out of arguments, logs and request files. Test bad certificates simulated by curl failure, non-2xx, malformed JSON, timeout, shell metacharacters and cleanup. Block real network access in tests.

### C. GitHub

Own `src/github.lua`, `tests/test_github.lua` and `tests/fixtures/github/`.

- Read `viewer.status` with `emoji`, `message`, `expiresAt`, `indicatesLimitedAvailability` and `organization { __typename }`. Treat any GraphQL errors, including partial HTTP 200 results, as failure. Protect organization-restricted statuses because omitting `organizationId` on write makes a status public.
- Normalize native emoji and [GitHub names](https://api.github.com/emojis), including both `:moon:` and `:waxing_gibbous_moon:` for 🌔. Use GraphQL variables for [`changeUserStatus`](https://docs.github.com/en/graphql/reference/users#changeuserstatusinput). Pass the final read to `github.write` and verify the new emoji and unchanged message.
- Test all eight phases, both aliases, private and busy statuses, missing fields, null status, expired credentials, partial data and unexpected mutation results.

### D. Slack

Own `src/slack.lua`, `tests/test_slack.lua` and `tests/fixtures/slack/`.

- Read the calling user's [profile](https://docs.slack.dev/reference/methods/users.profile.get/). Require `ok == true`. Normalize known workspace shortcodes explicitly. Protect nonzero expiration and any nonempty text. Treat unknown emoji as protected.
- Call [`users.profile.set`](https://docs.slack.dev/reference/methods/users.profile.set/) with only `profile = {status_text="", status_emoji=":full_moon:", status_expiration=0}` using the chosen phase's shortcode. Omit `user`. Check `ok` and the returned profile. If Slack rejects blank text, report it and stop. No invisible characters or automatic phase names.
- Test all shortcodes, invalid emoji, blank-text rejection, calendar/temporary overrides, missing scopes, revoked tokens, throttling and HTTP 200 with `ok=false`.

### E. Packaging and CI

Own `action.yml`, `.github/workflows/ci.yml`, `examples/private-workflow.yml`, `docs/deployment.md` and `tests/test_action.sh`.

- Package a [composite action](https://docs.github.com/en/actions/tutorials/create-actions/create-a-composite-action) for Ubuntu 24.04. Resolve code via `github.action_path` and run `lua5.4 -E` in that directory. Validate platform and apply inputs through quoted environment variables. Default to preview. Require the caller to install Lua and check curl before the credential-bearing step. No privileged setup inside that step.
- Public CI runs syntax checks, offline tests and fake action smoke tests without profile secrets. Test Lua 5.4 and 5.5. Check invocation from an unrelated working directory. Pin external actions by reviewed full commit SHA. Avoid `pull_request_target` and untrusted caches in privileged runs.
- Keep the private caller example outside `.github/workflows/`. Use `ubuntu-24.04`, `permissions: {}`, independent GitHub and Slack jobs, no checkout, a five-minute job timeout and concurrency per platform with cancellation disabled. Each job installs `lua5.4` first. Only the action step receives `MOON_TOKEN`, mapped from `MOON_GITHUB_TOKEN` or `SLACK_USER_TOKEN`. Pin the public action to a reviewed full SHA. Make placeholders unmistakable.
- Start with manual preview only. Document how to enable apply and `17 */6 * * *` UTC after approval. Calculate at actual run time. [Schedules can be delayed](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#schedule). Check private [compute usage](https://docs.github.com/en/billing/concepts/product-billing/github-actions) and spending controls before enabling. Four runs daily with two one-minute jobs use up to 248 billed minutes in a 31-day month, assuming both stay under one minute. Installation time can increase this.

## Integration and review

Coordinator tests the full CLI against fakes: empty, identical, outdated, protected, changed between reads, failed read and ambiguous write. Assert exact write counts and absence of secrets or profile content in logs. Verify one platform's failure leaves the other runnable. Run the suite under both interpreters and record any unavailable runtime. Review the action from a clean directory. Document setup, pause, recovery and the manual-moon limitation.

An independent reviewer checks the diff for accidental credential exposure, untrusted code execution, unsafe profile writes and incorrect time handling. Return concrete findings with file locations. Resolve and rerun affected tests before calling the offline build complete.

## Owner-approved checks and rollout

These steps require separate authorization. Treat each platform independently. Use a test account or a confirmed blank profile. Keep tokens in private Actions secrets. Never paste credentials into issues, chat or examples.

1. Review source, dependency licenses, action pins and test results. Approve publication and private deployment separately. Keep the schedule disabled. Verify an actual hosted preview with synthetic data first.
2. GitHub: try a fine-grained personal token with account Profile write and no added repository access. Confirm read, one approved emoji write and readback. Support for this mutation is uncertain. If denied, stop for a permission decision. A classic [`user` scope](https://docs.github.com/en/apps/oauth-apps/building-oauth-apps/scopes-for-oauth-apps) also grants email and follow permissions.
3. Slack: use an approved app with user scopes `users.profile:read` and `users.profile:write`. Verify emoji-only rendering and readback in the target workspace. If [token rotation](https://docs.slack.dev/authentication/using-token-rotation/) is required, defer unattended Slack until secure refresh-token storage is designed. Do not weaken workspace policy.
4. Confirm a repeat run skips the write and a manual status survives. Restore the test profile only if it still matches the test write. Verify failure notifications and the spending cap. Enable only approved platforms. Observe one real phase change before proposing optional phase-name text.
5. To roll back, disable the schedule, cancel active runs and revoke affected tokens if exposed. Restore prior status only after confirming no newer user edit. Review the last known good SHA before resuming.

Discord personal status automation stays out of scope under [Discord's self-bot policy](https://support.discord.com/hc/en-us/articles/115002192352). Revisit only if a supported personal status API becomes available.
