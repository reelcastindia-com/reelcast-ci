# Troubleshooting

- **Status never appears on the PR:** check the trigger ran (private repo Actions), the dispatch token is
  valid and scoped to reelcast-ci, and the payload passed validation (see the run log).
- **Run skipped:** the PR head moved on. A newer run reports instead.
- **Checkout fails:** the checkout token lost access to that private repo.
- **Test fails only in CI:** check the runner's Node 24 / Python 3.13 / Bun 1.4.5 match the private repo.
