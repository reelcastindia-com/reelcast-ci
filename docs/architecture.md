# Architecture

`reelcast-ci` is a public repository that runs the test suites of private ReelCast repositories on
GitHub-hosted runners. Public repositories get standard runner minutes free, so private repositories do
not spend their own minutes on test runs.

## Repositories

| Key | Repository | Default branch | Tests here |
|---|---|---|---|
| `reelcast-api` | reelcastindia-com/reelcast-api | `main` | full suite: checks, unit and services, admin frontend, admin e2e |
| `reelcast-ui` | reelcastindia-com/reelcast-ui | `master` | unit tests and Chromium site suite |
| `reelcast-studio` | reelcastindia-com/reelcast-studio | `main` | python (ruff, mypy, import-linter, pytest, MCP, migrations, OpenAPI), web (types, lint, build), compose smoke test |

Private Actions is disabled for all three repos. Central CI runs the tests and advisory PR reviews.

## Workflow inventory

| Workflow | Entry point | Work |
|---|---|---|
| [route.yml](../.github/workflows/route.yml) | Repository dispatch | Validate the event, post pending on PRs, select the suite, start review and report the test result |
| [api-tests.yml](../.github/workflows/api-tests.yml) | API route | Secret scan, dependency audit, TypeScript build, Python gateway and scraper checks, unit and service suites, admin frontend and full-stack browser tests |
| [ui-tests.yml](../.github/workflows/ui-tests.yml) | UI route | Node 24, npm clean install, Vitest coverage and Playwright on Chromium |
| [studio-tests.yml](../.github/workflows/studio-tests.yml) | Studio route | Python lint, format, types, imports, tests, MCP, migrations and OpenAPI; web types, lint and build; Compose smoke and restart persistence |
| [ai-review.yml](../.github/workflows/ai-review.yml) | Eligible PR or manual test | Review the filtered diff and post an advisory comment |
| [restore-test.yml](../.github/workflows/restore-test.yml) | Schedule or manual dispatch | Restore recent R2 dumps into disposable Postgres and send an alert |

## Triggers

The Cloudflare Worker `reelcast-ci-relay` is maintained in the private `reelcast-api` repo under `workers/ci-relay/`. The Mac relay is disabled. The Worker verifies each repository's signature, accepts only listed sources and checks the current GitHub head before dispatch. The Durable Object inbox persists queued events, retries failed dispatches and deduplicates completed delivery IDs for seven days. HTTP 202 means queued. Ignored events return 200.

Signed repository webhooks feed the external relay. It verifies the current GitHub head
before sending `reelcast-pr` for opened, reopened, synchronized and ready-for-review
same-repo, non-draft PRs, or `reelcast-push` with PR number 0 for default-branch pushes.
Workers Builds handles UI deployment separately. The relay verifies the merge and test results.

## Event flow

```
PR event or push to default branch
  -> signed webhook and external relay
  -> repository_dispatch to reelcast-ci with five payload fields only
  -> route.yml validates the payload (repo allowlist, SHA, refs, and PR number or push rules)
  -> the matching reusable workflow checks out the private repo at the exact commit (read-only token)
  -> tests run on GitHub-hosted runners, with advisory review for eligible PRs
  -> report job updates the commit status with the test result
```

## Dispatch payload

Five fields and nothing else: `repo` (full name), `pr_number` (integer; 0 for a push), `head_sha`
(40 hex), `head_ref`, `base_ref`. Secrets are never part of the payload.

## Status reporting

- PR runs post `ci/<repo>`, for example `ci/reelcast-api`. Before reporting, the run checks the PR head
  is still that commit; if a newer commit exists, it reports nothing.
- Push runs post `ci/<repo>-main`, for example `ci/reelcast-ui-main`, on the pushed commit. Nothing is
  checked against a PR head.
- Run titles show the repo, then `PR #n` or the branch name (`main push` or `master push`).
- PR checks show pending after validation, before tests start. The final result replaces pending on the same commit and context.
- GitHub Free for organizations does not support required checks on these private repositories.

## Advisory review

[The review script](../scripts/ai-review.py) compares the exact PR head with the base from their common ancestor. It sends the filtered diff and optional repository guidance to Vercel AI Gateway. The default model is Gemini 2.5 Flash. The default limit is 60,000 characters. API admin paths `apps/admin` and `docker/admin` are excluded. Empty diffs skip review.

The PR check reflects the selected tests. A review error can fail the overall run independently. Check the conversation for the comment. The report job can succeed while reporting a failed suite.

## UI deployment

Cloudflare Workers Builds separately tracks `reelcast-ui/master` with previews disabled. The deploy command runs `scripts/deploy-cloudflare.mjs` from the private UI repository. It checks the branch, merge SHA and Worker name and polls the relay for up to ten minutes. The gate requires a PR merged by `ramaeon` into master, the current master SHA, a trusted successful push status, the matching router run and validation log, and successful unit, Chromium and reporting jobs. Only then does Wrangler publish. A direct push can run CI but cannot deploy. API and Studio deployment are host operations outside this router.

## Concurrency

The group is `ci-<repo>-<pr_number>`, with `cancel-in-progress: true`. Parallel PRs run in parallel. A
newer push to the same default branch cancels the older one, so superseded runs show as cancelled.

## Restore tests

`restore-test.yml` runs daily, 30 minutes after each backup (reelcast-api 22:15 UTC, reelcast-studio 08:00 UTC), or by
hand, and fails when the newest backup was uploaded more than 24 hours ago. It restores the newest database backups of reelcast-api
(ott-ingest, Huginn) and reelcast-studio from R2 into throwaway Postgres containers. It is not dispatched by a private
repo and checks out no private code. The logs show database names and outcomes; restore details go to the alert
webhooks. GitHub disables schedules in a public repository after 60 days without a commit, so re-enable it under Actions
if the daily messages stop.

## Privacy rules

1. No artifacts uploaded from private code. Pass/fail summaries only.
2. Pytest and ruff print file names, counts and one-line messages. Vitest and Playwright may print short
   code excerpts on failure. The owner accepted that.
3. `persist-credentials: false` on every checkout.
4. Tokens are never printed and never passed to test commands.
5. Fork PRs are not run.
