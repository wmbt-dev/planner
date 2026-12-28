# Contributing

This is a personal project and the owner decides what goes in. Small fixes are welcome; for anything larger,
open an issue first so nobody builds what will not be merged.

- One branch and one pull request per issue, from an up-to-date `main`.
- Logic goes in `PlannerCore` with tests. The layering in the [README](README.md#architecture) is enforced by
  the linter; do not disable a rule to get past it.
- Before opening the pull request, run the four commands under
  [Build and run](README.md#build-and-run): tests pass, lint exits 0, both builds succeed.
- Commit messages and pull request titles follow [Conventional Commits](https://www.conventionalcommits.org):
  `type(scope): summary`, such as `fix(reminders): keep the cursor in the field`. The types are feat, fix, docs,
  style, refactor, perf, test, build, ci, chore and revert; the scope is optional. A hook checks it when you
  commit (`mise exec -- lefthook install` once per clone) and CI checks it on the pull request.
- Do not hand-edit `Planner.xcodeproj`, and leave the team, bundle identifiers and entitlements as they are.
- Say in the pull request what you verified and what you did not. Running the app touches real calendars and
  reminders, so say if you did not run it.
- No real calendar data, account names or keys in code, fixtures, screenshots or issues.

Contributions are accepted under the [GPL-3.0 licence](LICENSE) of the project.
