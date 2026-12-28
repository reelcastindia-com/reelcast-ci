# Setup

1. Create the public repo (done: reelcastindia-com/reelcast-ci).
2. Set default workflow permissions to read (done).
3. Create the three tokens in `secrets-and-permissions.md` and store them as secrets.
4. Add a trigger workflow to each private repo (added only after the tokens exist).
5. Open a throwaway PR in each private repo. Do not merge it.
6. Check the status appears on the PR head SHA, then add the context as a required check.

Status: steps 1-2 done. Steps 3-6 wait for the owner's tokens and approval.
