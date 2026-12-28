# Adding another repository

1. Add the repo key to the allowlist in the validation script.
2. Add a caller workflow `.github/workflows/<key>-ci.yml` that calls the reusable workflow with the repo's
   install and test commands.
3. Add the trigger workflow to the repo and its `CI_DISPATCH_TOKEN` secret.
4. Run a throwaway PR and check the five points in the plan's Phase 4.
