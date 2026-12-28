# Architecture

`reelcast-ci` is a public repository that runs the test suites of private ReelCast repositories on
GitHub-hosted runners. Public repositories get standard runner minutes free, so private repositories do
not spend their own minutes on test runs.

## Repositories

| Key | Repository | Visibility | Tests migrated here |
|---|---|---|---|
| `reelcast-api` | reelcastindia-com/reelcast-api | private | full suite (checks, node tests, admin frontend, admin e2e) |
| `reelcast-ui` | reelcastindia-com/reelcast-ui | private | unit tests and Chromium site suite |
| `reelcast-studio` | reelcastindia-com/reelcast-studio | private | none yet: no workflow exists today (decision pending) |

## Event flow

```
private PR event
  -> trigger workflow in the private repo (on pull_request)
  -> repository_dispatch to reelcast-ci, payload = five fields only
  -> reelcast-ci validates payload (repo allowlist, integer PR, 40-hex SHA)
  -> checkout of the private repo at the exact head SHA (read-only token, persist-credentials false)
  -> tests run on a GitHub-hosted runner
  -> status token writes a commit status on the private PR head SHA, linking to the public run
```

## Dispatch payload

Five fields and nothing else: `repo` (full name), `pr_number` (integer), `head_sha` (40 hex),
`head_ref`, `base_ref`. Secrets are never part of the payload.

## Status reporting

- Context names: `ci/reelcast-api`, `ci/reelcast-ui`, `ci/reelcast-studio`.
- Each run reports only for its own head SHA. Before reporting, the run checks the PR head is still that
  SHA; if a newer commit exists, the run reports nothing and exits.
- Required-check wiring happens in each private repo's branch protection, after a successful test PR.

## Concurrency

`concurrency` group is `ci-<repo>-<pr_number>`, `cancel-in-progress: true`. Parallel PRs run in parallel.

## Privacy rules

1. No artifacts uploaded from private code. Pass/fail summaries only.
2. Reporters print test names, counts and file paths, not source lines or assertion dumps.
3. `persist-credentials: false` on every checkout.
4. Tokens never printed and never passed to test commands.
5. Fork PRs are not run.
