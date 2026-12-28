# Adding another repository

1. Add the repo to the allowlist in `scripts/validate-dispatch.sh`, with its default branch.
2. Add a reusable workflow `.github/workflows/<key>-tests.yml` that checks out the repo at the given SHA
   with `CI_CHECKOUT_TOKEN` and `persist-credentials: false`, and runs its test commands. Upload no artifacts.
3. Add a job for it in `.github/workflows/route.yml`, and add its result to the report job's env and to
   `scripts/report-status.sh`.
4. Add the repo and its default branch to the external relay allowlist. Configure a unique
   signing key and JSON webhooks for push and pull_request. Disable private Actions.
5. Give `CI_CHECKOUT_TOKEN` and `CI_STATUS_TOKEN` access to the new repo.
6. Open a PR, check the run title and `ci/<key>` status, then merge and check the
   `ci/<key>-main` status.
