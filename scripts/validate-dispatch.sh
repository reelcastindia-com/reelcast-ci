#!/usr/bin/env bash
# Validates a repository_dispatch payload. Inputs come only from env vars; nothing is executed.
# Writes key, repo, pr_number and sha to $GITHUB_OUTPUT on success.
set -euo pipefail

case "${REPO:-}" in
  reelcastindia-com/reelcast-api) key=reelcast-api; default_branch=main ;;
  reelcastindia-com/reelcast-ui) key=reelcast-ui; default_branch=master ;;
  reelcastindia-com/reelcast-studio) key=reelcast-studio; default_branch=main ;;
  *) echo "Repository not in the allowlist" >&2; exit 1 ;;
esac

[[ "${HEAD_SHA:-}" =~ ^[0-9a-f]{40}$ ]] || { echo "Head SHA is not 40 hex characters" >&2; exit 1; }
# Git allows @ # + = in branch names. Refs are only compared or displayed, never run, so these are safe.
[[ "${HEAD_REF:-}" =~ ^[A-Za-z0-9._/@#+=-]{1,200}$ ]] || { echo "Head ref has unexpected characters" >&2; exit 1; }
[[ "${BASE_REF:-}" =~ ^[A-Za-z0-9._/@#+=-]{1,200}$ ]] || { echo "Base ref has unexpected characters" >&2; exit 1; }

case "${EVENT_TYPE:-}" in
  reelcast-pr)
    [[ "${PR_NUMBER:-}" =~ ^[1-9][0-9]{0,8}$ ]] || { echo "PR number is not a positive integer" >&2; exit 1; }
    kind=pr
    ;;
  reelcast-push)
    # A push to the repo's default branch: no PR, so the number must be 0 and both refs must be that branch.
    [[ "${PR_NUMBER:-}" == "0" ]] || { echo "push event must carry pr_number 0" >&2; exit 1; }
    [[ "${HEAD_REF:-}" == "$default_branch" && "${BASE_REF:-}" == "$default_branch" ]] || { echo "push event must be for the default branch" >&2; exit 1; }
    kind=push
    ;;
  *) echo "Unknown event type" >&2; exit 1 ;;
esac

{
  echo "key=${key}"
  echo "kind=${kind}"
  echo "repo=${REPO}"
  echo "pr_number=${PR_NUMBER}"
  echo "sha=${HEAD_SHA}"
} >> "$GITHUB_OUTPUT"
echo "Accepted ${REPO} ${kind} ${PR_NUMBER} at ${HEAD_SHA}"
