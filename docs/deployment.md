# Run MoonMood privately

Use a dedicated private runner repository. Restrict workflow edits:
anyone who can change the workflow could expose its secrets.

## Set up the workflow

The deployed runner bundles a tested copy of MoonMood to avoid sharing
the private action. The [example workflow](../examples/private-workflow.yml)
calls the action remotely. To use the example:

1. Check that CI passed for the commit you reviewed. For a private action,
   review who gains access before enabling [action sharing](https://docs.github.com/en/actions/how-tos/reuse-automations/share-across-private-repositories).
2. Copy the example to `.github/workflows/moonmood.yml` on the runner's
   default branch. Remove unused jobs and replace the owner and SHA
   placeholders with the repository owner and full 40-character commit SHA.
3. Add one Actions secret per service. Pass it only to that service's
   action step as `MOON_TOKEN`. Keep tokens out of arguments and logs.

## Choose a token

- GitHub (`MOON_GITHUB_TOKEN`): a classic personal access token with only
  [`user`](https://docs.github.com/en/apps/oauth-apps/building-oauth-apps/scopes-for-oauth-apps) worked.
  This scope also grants email and follow permissions. Fine-grained Profile
  write returned `github_forbidden` in testing.
- Slack (`SLACK_USER_TOKEN`): use a user token with `users.profile:read`
  and `users.profile:write`. If the workspace requires [token rotation](https://docs.slack.dev/authentication/using-token-rotation/),
  leave scheduling off until secure token refresh is available.

## Preview and schedule

Run **Actions → MoonMood → Run workflow**. A preview reads your live
status. Once approved, set `apply: 'true'` for that job and run it manually.
Check that GitHub kept your text or Slack displayed the emoji alone.
Run again and expect `unchanged`. Leave Slack disabled if either check fails.

Check [Actions usage](https://docs.github.com/en/billing/concepts/product-billing/github-actions),
spending limits and failure notifications. To run every six hours at
17 minutes past the hour (UTC), add this under `on` alongside `workflow_dispatch`:

```yaml
  schedule:
    - cron: '17 */6 * * *'
```

## Pause or recover

Disable the workflow or remove the affected job and cancel outstanding runs.
Preview mode still reads your profile. Pause before setting a manual emoji:
a last-second edit can be overwritten, and clearing a status lets the moon return.

After `write_unverified`, check your profile and preview before retrying.
Preserve newer edits. Revoke exposed tokens immediately. To roll back,
restore the last trusted version and resume in preview mode.
