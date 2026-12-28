# Operating the four repositories

## Configuration

1. Keep GitHub Actions disabled in the three private repos. Enable public Actions in `reelcast-ci` with read-only default workflow permissions.
2. Install the relay GitHub App on the three sources and central CI. Configure the Cloudflare Worker from `reelcast-api/workers/ci-relay` with the Durable Object binding and [secret names](secrets-and-permissions.md). Use a separate webhook secret for each source, JSON payloads, TLS verification and push plus pull_request events.
3. Configure central checkout, reporting, review and restore credentials. Test jobs check out the exact SHA with credentials persistence disabled.
4. Connect Workers Builds to `reelcast-ui/master`. Use Node 24, disable preview builds and set the build command to `npm ci && NITRO_PRESET=cloudflare-module npm run build`. Use `node scripts/deploy-cloudflare.mjs` as the deploy command. Keep runtime credentials in Cloudflare.
5. Keep the [restore workflow](../.github/workflows/restore-test.yml) enabled. Confirm alert delivery independently of PR checks.

## Verification

- Ping each webhook and inspect delivery results. Open a same-repository, non-draft PR. Check the central run title and SHA, pending and final status, and review comment.
- Verify the default-branch status after a normal merge. For UI, verify the build and serving version match the merge SHA. A failed or unmerged PR cannot qualify.
- Confirm zero new runs in private Actions histories. See [verification history](rollout.md), [troubleshooting](troubleshooting.md) and [onboarding](onboarding.md).
