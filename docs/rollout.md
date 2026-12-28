# Rollout record

Record of how the centralised CI was built and verified, 2026-12-28. Design: [architecture.md](architecture.md).
Tokens and permissions: [secrets-and-permissions.md](secrets-and-permissions.md). Runbooks: [setup.md](setup.md),
[onboarding.md](onboarding.md), [troubleshooting.md](troubleshooting.md), [minutes.md](minutes.md).

## Current verification

The initial workflow migration below is historical. The current path uses Cloudflare webhooks and public CI. Private Actions and the Mac relay are disabled. [PR #9](https://github.com/reelcastindia-com/reelcast-ci/pull/9) added pending status after validation.

| Repository | Pending to success | Intentional test failure |
|---|---|---|
| API | [PR #177](https://github.com/reelcastindia-com/reelcast-ci/actions/runs/52326816561) | [PR #178](https://github.com/reelcastindia-com/reelcast-ci/actions/runs/52328886610) |
| UI | [PR #88](https://github.com/reelcastindia-com/reelcast-ci/actions/runs/52326817163) | [PR #89](https://github.com/reelcastindia-com/reelcast-ci/actions/runs/52328219770) |
| Studio | [PR #61](https://github.com/reelcastindia-com/reelcast-ci/actions/runs/52326816913) | [PR #62](https://github.com/reelcastindia-com/reelcast-ci/actions/runs/52328888395) |

All six dummy PRs were closed without merging. The three failure probes showed a red X and Checks failed. The [UI merge run](https://github.com/reelcastindia-com/reelcast-ci/actions/runs/52313951436) passed before Cloudflare deployed the merge SHA. The [manual restore run](https://github.com/reelcastindia-com/reelcast-ci/actions/runs/52295749906) passed Studio and Huginn and failed ott-ingest. Restore verification remains separate from PR CI.

## Original migration

The entries below describe the initial rollout only. For current settings use [setup](setup.md) and [architecture](architecture.md).

### Goal

Run the tests of three private repos on GitHub-hosted runners of this public repo, so their Actions minutes are not
used. Each commit still gets a status in its private repo.

## What was merged

| Repo | Trigger PR | Removal PR | Result |
|---|---|---|---|
| reelcastindia-com/reelcast-api | #170 (adds `ci-dispatch.yml`, `ci-dispatch-main.yml`) | #171 (removes `main.yml`) | merged |
| reelcastindia-com/reelcast-ui | #82 (targets `master`) | #83 (removes `tests.yml`) | merged |
| reelcastindia-com/reelcast-studio | #56 (adds trigger files) | none: Studio had no GitHub test workflow | merged |

Removal PRs were stacked on their trigger branches and retargeted to each repo's default branch before merging.
The merges triggered the push route, so the first post-merge runs came from the merges themselves.

## reelcast-ci history on `main`

| Commit | Change |
|---|---|
| `00af12c` | README |
| `771f769` | Phase 2 design docs |
| `0cc4fbb` | Route, API and UI reusable workflows, validator, status reporter |
| `5568a1a` | Run titles show repo and PR; Studio test pipeline |
| `d0cf715` | Push-to-default-branch route (`reelcast-push`, PR number 0, status `ci/<repo>-main`) |
| `4d70732` | Push run titles |
| `3065923` | Validator uses each repo's own default branch (`master` for UI) |
| `a1550a6` | Push run titles show the branch name |
| `a861bc4` | Docs refreshed to the finished setup |

## Secrets and token scopes

Names only; values are not stored anywhere in this repo.

- `CI_DISPATCH_TOKEN`: in each private repo. Sends `repository_dispatch` to reelcast-ci.
- `CI_CHECKOUT_TOKEN`: in reelcast-ci. Read-only checkout of the three private repos.
- `CI_STATUS_TOKEN`: in reelcast-ci. Commit statuses: write and Pull requests: read, on all three repos. The first
  status attempts failed with 403 until Pull requests: read was added.

## Verification record

Run IDs are in reelcast-ci's Actions tab.

PR path:
- reelcast-api #170: run `52269353902`. checks, unit, services, admin-frontend and admin-stack all passed. The report
  step first failed with 403, then passed on rerun; `ci/reelcast-api` = success.
- reelcast-ui #82: run `52269364845`. unit and e2e passed. Report passed on rerun; `ci/reelcast-ui` = success.
- reelcast-studio #56: run `52270413957`. python, web and compose passed. Report passed on rerun;
  `ci/reelcast-studio` = success.

Push path (after the merges):
- reelcast-studio `main`: run `52277482186`, success. `ci/reelcast-studio-main` = success.
- reelcast-ui `master`: run `52277664555`, success. `ci/reelcast-ui-main` = success.
- reelcast-api `main`: run `52277669790`, success. `ci/reelcast-api-main` = success.

Earlier push-path test, before the merges: a `reelcast-push` payload sent by hand for the api trigger commit, run
`52272830982`, passed with `ci/reelcast-api-main` = success.

Negative tests (validation rejects bad input before any checkout):
- `52274087033` (api) and `52276455775` (ui): deliberately bad `base_ref`, failed at validate as designed.

Run titles verified: `reelcast-api PR #n`, `reelcast-api main push`, `reelcast-ui master push`.

## Issues found and how they were resolved

- **403 on status posting:** `CI_STATUS_TOKEN` lacked Pull requests: read. Fixed by the owner; reruns passed.
- **Wrong default branch for UI:** the UI default branch is `master`, not `main`. Push trigger and validator were
  corrected (`3065923`) and the UI trigger branch was updated. Caught before merge.
- **PR runs picking up a push:** a push test run showed `pr 82` because a PR synchronize event started a run on the
  same commit. Checked by matching the run list to the `validate` log lines.
- **Runs cancelled:** a newer push cancels an older run through the concurrency group. This is intended.
- **Parallel repo runs:** the three repos' runs execute in parallel without interfering.

## Not verified

- The stale-SHA guard in `report-status.sh` (it skips reporting for a PR whose head moved on) has not been exercised.
- A real test failure posting `failure` has not been exercised. The failure path so far was a 403 from the token and
  a deliberately bad payload.
- Minutes saved: not measured. Needs a week of billing data. See [minutes.md](minutes.md).
- Tokens and source in logs: the workflow files were checked, but run logs were only spot-checked.
- Branch protection: not configured, by owner decision.

## Uncommitted work in this checkout (not part of this record)

- `.github/workflows/restore-test.yml`, `scripts/restore-test.sh`: daily restore test for the API and Studio
  database backups in R2. Added by another session. Not committed.
- Edits to `docs/architecture.md` and `docs/secrets-and-permissions.md` that describe that restore test. Not committed.

## Owner actions taken

- Authorised creation of the public `reelcast-ci` repo (built by the assistant), and set its workflow token to read-only.
- Added the three CI tokens, and Pull requests: read on `CI_STATUS_TOKEN`.
- Approved and merged the trigger and removal PRs.
- Accepted that Vitest and Playwright may print short code excerpts in public logs on failure.
