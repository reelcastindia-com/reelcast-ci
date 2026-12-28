# Troubleshooting

- **No run appears:** check the repository webhook delivery, relay host and GitHub CLI authentication.
  Redeliver a failed event from the repository webhook settings.
- **Run fails at validate:** the log names the rule that failed (allowlisted repo, SHA format, refs, PR or
  push rules). A push must name the repo's default branch.
- **Status step fails with 403:** `CI_STATUS_TOKEN` needs Commit statuses: write and Pull requests: read,
  and the repo must be selected on the token.
- **Run cancelled:** a newer push or PR commit superseded it. That's expected.
- **Status never appears on the PR:** the PR head has moved on, so the run chose not to report.
- **Checkout fails:** `CI_CHECKOUT_TOKEN` lost access to that private repo.
- **Test fails only in CI:** check Node 24 / Python 3.13 / Bun 1.4.5 match the private repo.
- **Run title shows the wrong branch or PR:** the title comes from the payload, so check what the trigger sent.
