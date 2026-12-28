# Secrets and permissions

No values are stored in this repository. Names only.

## Tokens (fine-grained personal access tokens or a GitHub App)

| Token | Stored in | Repositories | Permission | Used by |
|---|---|---|---|---|
| `CI_DISPATCH_TOKEN` | each private repo's Actions secrets | `reelcast-ci` only | Contents: write (required by repository_dispatch) | trigger workflow in the private repo |
| `CI_CHECKOUT_TOKEN` | `reelcast-ci` Actions secrets | the three private repos | Contents: read | checkout step |
| `CI_STATUS_TOKEN` | `reelcast-ci` Actions secrets | the three private repos | Commit statuses: write | final reporting step only |

Rules: no token is passed to test commands; the status token is used only in the reporting step, after
tests finish. A GitHub App is preferred over personal tokens if it is set up later.

## Repository settings (reelcast-ci)

- Default workflow token permissions: read (set 2026-12-28).
- Branch protection on `main`: review required for workflow changes.
- Actions from outside collaborators: require approval.

## Required from the owner

Add the three tokens above at repo or org level. Until they exist, the caller workflows cannot run.
