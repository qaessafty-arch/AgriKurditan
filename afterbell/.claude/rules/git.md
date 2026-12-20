# Git and GitHub discipline

- Before any change: `git status`, `git branch --show-current`, `git log -1`.
  Uncommitted changes you did not make: stop and report; never stash, reset or
  overwrite them.
- Work on a feature branch `claude/<short-topic>` from the latest `main`.
- Small, logical commits; message says what and why. Do not mix unrelated
  changes (framework, gameplay, assets) in one commit.
- Push with `git push -u origin <branch>`. Never force-push, delete branches,
  change the default branch, push to `main`, merge into `main`, tag a release
  or deploy. The owner merges.
- Open the PR as a **draft**, using this repo's PR habits: title
  "Stage/area: what changed", body with what changed, why, tests run (with
  TESTED / NOT RUN), what is not done.
- Never commit secrets, keystores, `builds/`, `.godot/` or generated exports
  (already in `.gitignore`).
- Touch only `afterbell/`. Never edit `backend.py`, `index.html`,
  `requirements.txt`, `architecture-3d/`, `afterbell/prototype-2d/`.
- Large binary assets: say their size in the PR; ask before adding over 20 MB in
  one PR.
