#!/usr/bin/env bash
# Publish pending after validation and the final result after tests.
# Both updates use the same context and skip superseded PR heads.
set -euo pipefail

if [[ "$KIND" == "pr" ]]; then
  # Skip reporting if the PR head has moved on. A push to main has no PR to check.
  current_head=$(gh api "repos/${REPO}/pulls/${PR_NUMBER}" --jq '.head.sha')
  if [[ "$current_head" != "$SHA" ]]; then
    echo "PR head is now ${current_head}; not reporting for superseded ${SHA}"
    exit 0
  fi
  context="ci/${KEY}"
else
  context="ci/${KEY}-main"
fi

if [[ "${1:-}" == pending && "$KIND" == pr ]]; then
  result=pending
else
  case "$KEY" in
    reelcast-api) result="$API_RESULT" ;;
    reelcast-ui) result="$UI_RESULT" ;;
    reelcast-studio) result="$STUDIO_RESULT" ;;
    *) echo "Unknown key ${KEY}" >&2; exit 1 ;;
  esac
fi

case "$result" in
  pending) state=pending; text="Central CI is running" ;;
  success) state=success; text="All checks passed" ;;
  failure) state=failure; text="Checks failed" ;;
  cancelled) state=error; text="Run was cancelled" ;;
  *) state=error; text="Run ended with result: ${result}" ;;
esac

gh api --method POST "repos/${REPO}/statuses/${SHA}" \
  -f state="$state" \
  -f context="$context" \
  -f description="$text" \
  -f target_url="$RUN_URL"
echo "Reported ${state} for ${REPO} ${SHA}"
