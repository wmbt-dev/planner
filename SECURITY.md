# Security

## Reporting a vulnerability

Please report it privately, not in a public issue: on this repository's **Security** tab, choose
**Report a vulnerability** (GitHub private vulnerability reporting). Say what you found, how to reproduce it
and which version or commit you used.

This is a personal project maintained by one person in their spare time. You will get an answer, but there is
no promised response time and no bounty.

## What matters most here

- Anything that sends calendar, reminder or location data somewhere the [README](README.md#privacy) does not
  name.
- Anything that exposes the user's API key, in the Keychain or on the way to the provider.
- Text in an event, an invitation or a reminder that makes the app, or the language model behind the AI
  features, do something the user did not ask for.
- The build and release scripts in `.github/workflows` and `Planner/ci_scripts`.

## Never include

Real API keys, or real calendar and reminder content, in a report, an issue or a pull request.
