# Contributing

This is a personal project and the owner decides what goes in. Small fixes are welcome; for anything larger,
open an issue first so nobody builds what will not be merged.

- One branch and one pull request per issue, from an up-to-date `main`. The pull request's description closes
  its issue (`Closes #12`); CI checks that it does.
- Logic goes in `PlannerCore` with tests. The layering in the [README](README.md#architecture) is enforced by
  the linter; do not disable a rule to get past it.
- A pull request with a `feat` or a `fix` adds one line to [CHANGELOG.md](CHANGELOG.md) under `## Unreleased`,
  in `### New` or `### Fixed`: what the user sees, in plain words, not the commit subject. Keep it on one line; the
  app's "What's New" page, the TestFlight notes and the GitHub release show it as it is written.
- Before opening the pull request, run the four commands under
  [Build and run](README.md#build-and-run): tests pass, lint exits 0, both builds succeed.
- Commit messages and pull request titles follow [Conventional Commits](https://www.conventionalcommits.org):
  `type(scope): summary`, such as `fix(reminders): keep the cursor in the field`. The types are feat, fix, docs,
  style, refactor, perf, test, build, ci, chore and revert; the scope is optional. [cocogitto](https://docs.cocogitto.io) checks it in a hook when you commit (`mise install` and `mise exec -- lefthook install` once per clone)
  and in CI on the pull request.
- Do not hand-edit `Planner.xcodeproj`, and leave the team, bundle identifiers and entitlements as they are.
- Say in the pull request what you verified and what you did not. Running the app touches real calendars and
  reminders, so say if you did not run it.
- No real calendar data, account names or keys in code, fixtures, screenshots or issues.

Contributions are accepted under the [GPL-3.0 licence](LICENSE) of the project.
