# Secrets and permissions

No values are stored in this repository. Names only.

## Tokens (fine-grained personal access tokens or a GitHub App)

| Token | Stored in | Repositories | Permission | Used by |
|---|---|---|---|---|
| Relay GitHub App | Cloudflare Worker | three sources and reelcast-ci | Contents write, Actions read, PR read, statuses read | Scoped installation tokens for source reads, central dispatch and deployment checks |
| `CI_CHECKOUT_TOKEN` | `reelcast-ci` Actions secrets | the three private repos | Contents: read | checkout step in each test workflow |
| `CI_STATUS_TOKEN` | `reelcast-ci` Actions secrets | the three private repos | Commit statuses: write, Pull requests: read | pending and final status steps |

The relay uses `APP_ID`, `APP_KEY`, `INSTALLATION_ID` and separate `HOOK_API`, `HOOK_UI` and `HOOK_STUDIO` secrets. Source reads use read permissions, dispatch uses contents write on central CI, and run verification uses Actions read on central CI. Workers Builds owns its separate deployment token.

The review job uses `CI_REVIEW_TOKEN` for pull request comments and `VERCEL_AI_GATEWAY_API_KEY` for model requests. No token is passed to test commands. The status token is used after validation and after tests finish.

## Repository settings (reelcast-ci)

- Default workflow token permissions: read (set 2026-12-28).
- Central main requires a PR. GitHub Free does not support required checks on the private source repos.
- Actions from outside collaborators: require approval.

## Restore test secrets (`reelcast-ci` Actions secrets)

| Secret | What |
|---|---|
| `BACKUP_R2_ENDPOINT` | the R2 S3 endpoint |
| `API_BACKUP_R2_BUCKET`, `STUDIO_BACKUP_R2_BUCKET` | the two backup bucket names |
| `API_BACKUP_R2_READ_ACCESS_KEY_ID`, `API_BACKUP_R2_READ_SECRET_ACCESS_KEY` | R2 token, Object Read only, the API bucket |
| `STUDIO_BACKUP_R2_READ_ACCESS_KEY_ID`, `STUDIO_BACKUP_R2_READ_SECRET_ACCESS_KEY` | R2 token, Object Read only, the Studio bucket |
| `API_ALERT_WEBHOOK_URL`, `STUDIO_ALERT_WEBHOOK_URL` | where pass or fail is sent |

The R2 tokens can read whole database dumps. Only people with write access to this repository can change what uses them.
