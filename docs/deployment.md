# Run the action privately

The action repository starts private. The [caller example](../examples/private-workflow.yml)
is inactive here. It supports manual previews only. A preview reads a real
profile when given a real token. Keep deployment, live access, writes, scheduling
and publication subject to separate owner approval.

## Before deployment

1. Review the code, dependency licenses, action pins and offline CI results for
   the exact commit you plan to run. For a local smoke test, run
   `bash tests/test_action.sh` with Bash, Ruby (Psych) and `lua5.4` on PATH.
    It checks the composite step's arguments, then runs the real CLI with
    synthetic profiles and a local curl substitute.
2. After approval, use a dedicated private caller repository under the same
   owner. In the action repository, open **Settings → Actions → General →
   Access** and enable [private action sharing](https://docs.github.com/en/actions/how-tos/reuse-automations/share-across-private-repositories)
   for the caller's account or organization. Review the full scope first:
   other eligible repositories can use the action and their collaborators may
   see details in logs. If policy blocks sharing, stop. Publication isn't required.
   If the action later becomes public, keep the caller and secrets private.
3. Confirm the caller permits the action. Restrict write access and protect
   workflow changes: anyone who can change the workflow could expose its secrets.
   Copy the example to `.github/workflows/moon.yml` on the caller's default
   branch. Replace both `REPLACE-OWNER` values and each SHA placeholder with
   the reviewed full 40-character commit SHA. Remove jobs for unused platforms.
   Keep the remote `uses:` references, no checkout, and `permissions: {}`.
4. First run the fake CLI smoke test on a hosted runner via the action
   repository's CI. Confirm the synthetic preview succeeds before adding any
   real secrets. Never pass a synthetic token to the production endpoints.

## Approve one platform at a time

Use a test account or a confirmed blank profile. After live preview approval,
add the corresponding Actions secret in the private caller. Each Ubuntu 24.04
job installs Lua 5.4 and checks for curl 8.3+ before passing just its own
secret as `MOON_TOKEN` to the action step. Keep secrets out of inputs and logs.

- **GitHub:** `MOON_GITHUB_TOKEN`. Try a fine-grained personal token with
  account Profile write and no added repository access. Mutation support is
  uncertain. If denied, stop for a permission decision. The classic
  [`user` scope](https://docs.github.com/en/apps/oauth-apps/building-oauth-apps/scopes-for-oauth-apps)
  also grants email and follow permissions.
- **Slack:** `SLACK_USER_TOKEN`. Use an approved user token with
  `users.profile:read` and `users.profile:write`. If the workspace requires
  [rotation](https://docs.slack.dev/authentication/using-token-rotation/),
  defer unattended use until secure refresh storage exists. Stop if Slack
  rejects blank text or the emoji fails to render alone.

In **Actions → Personal moon status → Run workflow**, select the reviewed
default branch. Verify the preview and unchanged profile. After write approval,
set `apply: 'true'` only in that job and run manually. Check the result on the
profile and confirm a repeat run skips the write. Verify that GitHub keeps
the exact status text when replacing an emoji and Slack skips a text status.
Restore the previous status only if the test update is still
present. Confirm failure notifications before scheduling.

## Schedule, pause and recover

Check [private Actions usage](https://docs.github.com/en/billing/concepts/product-billing/github-actions)
and the spending cap first. Four daily runs with two jobs taking under one
minute each use up to 248 billed minutes in a 31-day month. Installation can
push a job over one minute. After scheduling approval, keep only approved jobs
and replace the caller's trigger block with:

```yaml
'on':
  workflow_dispatch:
  schedule:
    - cron: '17 */6 * * *'
```

Runs target 00:17, 06:17, 12:17 and 18:17 UTC. [Schedules can be delayed](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#schedule);
the action calculates the phase when it runs. Observe a real phase change.

To pause one platform, remove its job and cancel its queued or active runs.
Setting `apply: 'false'` still allows reads. Clearing your status makes it
eligible again. A permanent unrestricted moon with no text looks identical
to one the action wrote. A manual change between the last read and the write
can still be overwritten.

For rollback, disable the caller workflow, cancel outstanding runs and revoke
any exposed tokens. Check the current profile before restoring anything; keep
newer edits. After an uncertain write, preview again before allowing another
write. Review the last known good SHA and resume in manual preview mode.
