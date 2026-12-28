#!/usr/bin/env bash
# Posts an error status when validation rejects a dispatch, so the private commit is not silent.
# Posts only for an allowlisted repo and a 40-hex SHA. Runs only in the rejected job, the only
# step that sees CI_STATUS_TOKEN (as GH_TOKEN). The payload is never run as a command.
set -euo pipefail

case "${REPO:-}" in
  reelcastindia-com/reelcast-api) key=reelcast-api ;;
  reelcastindia-com/reelcast-ui) key=reelcast-ui ;;
  reelcastindia-com/reelcast-studio) key=reelcast-studio ;;
  *) echo "Repository not in the allowlist; no status posted"; exit 0 ;;
esac

[[ "${HEAD_SHA:-}" =~ ^[0-9a-f]{40}$ ]] || { echo "SHA is not valid; no status posted"; exit 0; }

case "${EVENT_TYPE:-}" in
  reelcast-pr) context="ci/${key}" ;;
  reelcast-push) context="ci/${key}-main" ;;
  *) echo "Unknown event type; no status posted"; exit 0 ;;
esac

gh api --method POST "repos/${REPO}/statuses/${HEAD_SHA}" \
  -f state=error \
  -f context="$context" \
  -f description="Payload rejected by the CI check; see the reelcast-ci run log" \
  -f target_url="$RUN_URL" >/dev/null
echo "Reported error for ${context} on ${HEAD_SHA}"
