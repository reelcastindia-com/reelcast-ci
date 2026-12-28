#!/usr/bin/env bash
# Daily proof that the newest database backups in R2 restore: restore-test.sh <api|studio>
#
# For each database: download the newest daily dump, fail if it was uploaded more than 24 hours ago (the last backup
# did not happen), restore it into a throwaway Postgres (no network, one transaction) and send pass or fail to the alert webhook.
#
# THIS REPOSITORY IS PUBLIC, SO ITS LOGS ARE TOO. Print only the database name and OK or FAILED. File names, sizes and
# database errors (which can quote rows) go to the webhook only.
#
# Needs: R2_ENDPOINT, R2_BUCKET, R2_ACCESS_KEY_ID, R2_SECRET_ACCESS_KEY (a read-only token) and WEBHOOK_URL (Slack or
# Discord). NO_NOTIFY=1 sends nothing.
set -uo pipefail
umask 077

EMPTY=e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855
CONTAINER=restore-test-$$
FAILED=0
REPORT=""
target=${1:-}
case $target in api | studio) ;; *) echo "usage: restore-test.sh <api|studio>" >&2; exit 2 ;; esac
WORK=$(mktemp -d "${TMPDIR:-/tmp}/restore-test.XXXXXX") || exit 1
trap 'docker rm -f "$CONTAINER" >/dev/null 2>&1; rm -rf "$WORK"' EXIT

ok() { echo "$1: OK"; REPORT+="$1: OK, $2"$'\n'; }
bad() { echo "$1: FAILED (details are in the alert message)"; REPORT+="$1: FAILED, $2"$'\n'; FAILED=1; }

# r2 <key-or-query> [curl args]. The keys go to curl on stdin so they never show in the process list. Errors are
# dropped because they can carry the address.
r2() {
  local target=$1
  shift
  printf 'user = "%s:%s"\n' "$R2_ACCESS_KEY_ID" "$R2_SECRET_ACCESS_KEY" |
    curl -K - -sS --fail --connect-timeout 20 --max-time 1800 --aws-sigv4 aws:amz:auto:s3 \
      -H "x-amz-content-sha256: $EMPTY" "$@" "${R2_ENDPOINT%/}/$R2_BUCKET$target" 2>/dev/null
}

# test_one <name> <database user and name> <postgres image> <list prefix> <daily key pattern>
test_one() {
  local name=$1 db=$2 image=$3 prefix=$4 pattern=$5 key uploaded age roles role output started tries=0 totals
  key=$(r2 "?list-type=2&prefix=$prefix" | grep -o '<Key>[^<]*</Key>' | sed 's/<[^>]*>//g' |
    grep -E "$pattern" | sort | tail -n 1)
  [[ -n $key ]] || { bad "$name" "no daily backup found in R2 (or R2 refused the token)"; return; }
  # The daily run starts 30 minutes after the backup, so a missed backup leaves one that is over a day old.
  uploaded=$(r2 "/$key" --head | tr -d '\r' | sed -n 's/^[Ll]ast-[Mm]odified: //p')
  age=$(python3 -c 'import email.utils as e,sys,time; print(int((time.time()-e.parsedate_to_datetime(sys.argv[1]).timestamp())//3600))' "$uploaded" 2>/dev/null) ||
    { bad "$name" "could not read the upload time of $key"; return; }
  ((age < 24)) || { bad "$name" "no new backup: $key was uploaded $age hours ago"; return; }
  r2 "/$key" -o "$WORK/dump" || { bad "$name" "could not download $key"; return; }

  docker rm -f "$CONTAINER" >/dev/null 2>&1
  docker run -d --quiet --name "$CONTAINER" --network none -e POSTGRES_USER="$db" -e POSTGRES_DB="$db" \
    -e POSTGRES_HOST_AUTH_METHOD=trust "$image" >/dev/null 2>&1 ||
    { bad "$name" "the throwaway server did not start"; return; }
  # TCP answers only once the image's first-start setup has finished.
  until docker exec "$CONTAINER" pg_isready -q -h 127.0.0.1 -U "$db"; do
    ((++tries < 90)) || { bad "$name" "the throwaway server was not ready in 3 minutes"; return; }
    sleep 2
  done

  # Dumps grant to database logins, and logins are not part of a dump. Create the ones the dump names.
  roles=$(docker exec -i "$CONTAINER" pg_restore --schema-only -f - <"$WORK/dump" 2>/dev/null |
    grep -E '^(GRANT|REVOKE|ALTER DEFAULT PRIVILEGES) ' |
    sed -nE 's/.* (TO|FROM) "?([A-Za-z0-9_]+)"?( WITH GRANT OPTION)?;$/\2/p' | sort -u | grep -vxE "PUBLIC|$db")
  for role in $roles; do
    docker exec "$CONTAINER" psql -q -U "$db" -d "$db" -c "CREATE ROLE \"$role\"" >/dev/null 2>&1
  done

  started=$SECONDS
  if ! output=$(docker exec -i "$CONTAINER" pg_restore -U "$db" -d "$db" --no-owner --single-transaction \
    <"$WORK/dump" 2>&1); then
    bad "$name" "$key does not restore. $(grep -E 'ERROR|DETAIL' <<<"$output" | head -n 2 | tr '\n' ' ' | cut -c1-300)"
    return
  fi
  totals="restored in $((SECONDS - started))s"
  docker exec "$CONTAINER" psql -q -U "$db" -d "$db" -c ANALYZE >/dev/null 2>&1
  totals+=" ($(docker exec "$CONTAINER" psql -U "$db" -d "$db" -Atc \
    "SELECT count(*) || ' tables, about ' || coalesce(sum(n_live_tup), 0) || ' rows' FROM pg_stat_user_tables" 2>/dev/null))"
  ok "$name" "$key $totals"
  docker rm -f "$CONTAINER" >/dev/null 2>&1
  rm -f "$WORK/dump"
}

if [[ -z ${R2_ENDPOINT:-} || -z ${R2_BUCKET:-} || -z ${R2_ACCESS_KEY_ID:-} || -z ${R2_SECRET_ACCESS_KEY:-} ]]; then
  bad "$target" "the R2 secrets are not set"
elif [[ $target == api ]]; then
  # The same Postgres major versions as the live databases.
  test_one ott-ingest ott pgvector/pgvector:pg16 ott-ingest%2F '^ott-ingest/ott-ingest-[0-9]{4}-[0-9]{2}-[0-9]{2}\.dump$'
  test_one huginn huginn postgres:18 huginn%2F '^huginn/huginn-[0-9]{4}-[0-9]{2}-[0-9]{2}\.dump$'
else
  test_one studio studio postgres:16-alpine backups%2F '^backups/[0-9]{8}T[0-9]{6}Z/studio\.dump$'
fi

if [[ ${NO_NOTIFY:-0} != 1 ]]; then
  [[ $FAILED == 0 ]] && verdict=passed || verdict=FAILED
  [[ $target == api ]] && title=ReelCast || title=Studio
  payload=$(python3 -c 'import json,sys; print(json.dumps({"text": sys.argv[1], "content": sys.argv[1]}))' \
    "$title daily restore test $verdict"$'\n'"$REPORT")
  printf 'url = "%s"\n' "${WEBHOOK_URL:-}" |
    curl -K - -sS --fail --max-time 30 -o /dev/null -H 'Content-Type: application/json' -d "$payload" 2>/dev/null ||
    { echo "The alert message was not sent"; exit 2; }
  echo "Alert message sent"
fi
exit $FAILED
