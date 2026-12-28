# Setup

Current state, 2026-12-28. Every step is done for the three repos.

1. Public repo `reelcastindia-com/reelcast-ci`, created. Default workflow token set to read.
2. Tokens: authenticated GitHub CLI on the relay host; `CI_CHECKOUT_TOKEN` and `CI_STATUS_TOKEN` in reelcast-ci.
   `CI_STATUS_TOKEN` needs Commit statuses: write and Pull requests: read, selected on all three repos.
3. Signed push and pull_request webhooks replace the trigger workflows. Private Actions is disabled.
4. Old test workflows removed in reelcast-api (#171) and reelcast-ui (#83). Studio had none.
5. Verified: PR runs, push runs on each default branch, status posting on PR heads and on default-branch commits.
6. Branch protection: not configured, by owner decision.

## Adding a repository

See [onboarding.md](onboarding.md).
