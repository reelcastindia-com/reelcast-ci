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

The old test workflows in reelcast-api and reelcast-ui were removed once the central pipeline was validated.
AI review workflows stay in their private repos.

## Triggers

Each private repo has one trigger workflow, `ci-dispatch.yml`, and one, `ci-dispatch-main.yml`.

- **Pull requests** (`ci-dispatch.yml`): sends `reelcast-pr` for opened, reopened, synchronized and
  ready-for-review same-repo, non-draft PRs.
- **Pushes to the default branch** (`ci-dispatch-main.yml`): sends `reelcast-push` with PR number 0. Also
  runs by hand (`workflow_dispatch`), but only from a branch that holds the file.

## Event flow

```
PR event or push to default branch
  -> trigger workflow in the private repo
  -> repository_dispatch to reelcast-ci with five payload fields only
  -> route.yml validates the payload (repo allowlist, SHA, refs, and PR number or push rules)
  -> the matching reusable workflow checks out the private repo at the exact commit (read-only token)
  -> tests run on GitHub-hosted runners
  -> report job posts a commit status on the private commit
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
- The status is what the private repo can see. No branch protection requires these checks (owner decision).

## Concurrency

The group is `ci-<repo>-<pr_number>`, with `cancel-in-progress: true`. Parallel PRs run in parallel. A
newer push to the same default branch cancels the older one, so superseded runs show as cancelled.

## Restore tests

`restore-test.yml` runs daily, 30 minutes after each backup (reelcast-api 22:15 UTC, reelcast-studio 08:00 UTC), or by
hand, and fails when the newest backup was uploaded more than 24 hours ago. It restores the newest database backups of reelcast-api
(ott-ingest, Huginn) and reelcast-studio from R2 into throwaway Postgres containers. It is not dispatched by a private
repo and checks out no private code. The logs print only the database name and OK or FAILED; details go to the alert
webhooks. GitHub disables schedules in a public repository after 60 days without a commit, so re-enable it under Actions
if the daily messages stop.

## Privacy rules

1. No artifacts uploaded from private code. Pass/fail summaries only.
2. Pytest and ruff print file names, counts and one-line messages. Vitest and Playwright may print short
   code excerpts on failure. The owner accepted that.
3. `persist-credentials: false` on every checkout.
4. Tokens are never printed and never passed to test commands.
5. Fork PRs are not run.
