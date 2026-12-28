# Troubleshooting

- **No run appears:** check the webhook delivery, Cloudflare Worker and GitHub App installation.
  Redeliver a failed event from repository settings. For a 202 response, inspect the relay queue and dispatch errors first.
- **Pending persists:** compare the latest commit with the validation log. Check for queued jobs, cancellation or a failed report. Reopen the PR or push a new commit to trigger a fresh run.
- **Red run but green PR status:** check the advisory review job. Only the selected test suite determines the PR check. Check the conversation for the actual comment.
- **UI deployment stopped:** check Workers Builds logs and the exact merge SHA. Confirm the owner merge, successful master status, matching central validation log and both test jobs.
- **Restore failure:** inspect the alert for the database and reason. Confirm the latest daily dump exists, is under 24 hours old and the read token covers its bucket. Use the central manual restore workflow to retest after correcting the cause.
- **Run fails at validate:** the log names the rule that failed (allowlisted repo, SHA format, refs, PR or
  push rules). A push must name the repo's default branch.
- **Status step fails with 403:** `CI_STATUS_TOKEN` needs Commit statuses: write and Pull requests: read,
  and the repo must be selected on the token.
- **Run cancelled:** a newer push or PR commit superseded it. That's expected.
- **Status never appears on the PR:** the PR head has moved on, so the run chose not to report.
- **Checkout fails:** `CI_CHECKOUT_TOKEN` lost access to that private repo.
- **Test fails only in CI:** check Node 24 / Python 3.13 / Bun 1.4.5 match the private repo.
- **Run title shows the wrong branch or PR:** the title comes from the payload, so check what the trigger sent.
