#!/usr/bin/env bash
# Validates a repository_dispatch payload. Inputs come only from env vars; nothing is executed.
# Writes key, repo, pr_number and sha to $GITHUB_OUTPUT on success.
set -euo pipefail

case "${REPO:-}" in
  reelcastindia-com/reelcast-api) key=reelcast-api ;;
  reelcastindia-com/reelcast-ui) key=reelcast-ui ;;
  reelcastindia-com/reelcast-studio) key=reelcast-studio ;;
  *) echo "Repository not in the allowlist" >&2; exit 1 ;;
esac

[[ "${PR_NUMBER:-}" =~ ^[0-9]{1,9}$ ]] || { echo "PR number is not an integer" >&2; exit 1; }
[[ "${HEAD_SHA:-}" =~ ^[0-9a-f]{40}$ ]] || { echo "Head SHA is not 40 hex characters" >&2; exit 1; }
[[ "${HEAD_REF:-}" =~ ^[A-Za-z0-9._/-]{1,200}$ ]] || { echo "Head ref has unexpected characters" >&2; exit 1; }
[[ "${BASE_REF:-}" =~ ^[A-Za-z0-9._/-]{1,200}$ ]] || { echo "Base ref has unexpected characters" >&2; exit 1; }

{
  echo "key=${key}"
  echo "repo=${REPO}"
  echo "pr_number=${PR_NUMBER}"
  echo "sha=${HEAD_SHA}"
} >> "$GITHUB_OUTPUT"
echo "Accepted ${REPO} PR #${PR_NUMBER} at ${HEAD_SHA}"
