# Secrets and permissions

No values are stored in this repository. Names only.

## Tokens (fine-grained personal access tokens or a GitHub App)

| Token | Stored in | Repositories | Permission | Used by |
|---|---|---|---|---|
| `CI_DISPATCH_TOKEN` | each private repo's Actions secrets | `reelcast-ci` only | Contents: write (required by repository_dispatch) | trigger workflows in the private repo |
| `CI_CHECKOUT_TOKEN` | `reelcast-ci` Actions secrets | the three private repos | Contents: read | checkout step in each test workflow |
| `CI_STATUS_TOKEN` | `reelcast-ci` Actions secrets | the three private repos | Commit statuses: write, Pull requests: read | report job only |

Rules: no token is passed to test commands. The status token is used only in the report job, after tests
finish. A GitHub App is preferred over personal tokens if it is set up later.

## Repository settings (reelcast-ci)

- Default workflow token permissions: read (set 2026-12-28).
- Branch protection: not configured, by owner decision.
- Actions from outside collaborators: require approval.
