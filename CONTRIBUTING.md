# Contributing to FenrirOS (dkbuild)

*Draft wording, 2026-12-15. Contributors are welcome.*

FenrirOS has one maintainer. AI tools (Claude, mainly) write a large part of the code, the package recipes and the documentation, under the maintainer's direction; the maintainer decides, runs
the builds, makes the releases and answers people. That is a lot of code for one person to keep up with, so **help is genuinely wanted**: testing, bug reports, recipes, documentation, translations,
packages you use every day.

## How the project will work once the public beta is out

People cannot contribute to code that is rewritten under them. After the public beta:

- Interfaces (recipe format, image files, command line) stay stable; a change to one is announced and explained.
- **Fix the root cause, with the smallest change that does it.** No polishing symptoms, no workaround that hides a bug. A change says why it is needed and how you checked it.
- Small changes, one purpose each, with the recipe comment or the test that shows it works.

## Issues and replies

- **A person opens the issue and a person answers it.** Using an AI to help you understand or write a fix is welcome. Issues written and posted by a bot, and automated replies, are not.
- Use the issue template (`.github/ISSUE_TEMPLATE/`). Say what you did, what you expected and what happened; include the package version and the relevant lines of the log.
- A diagnostic report tool is planned (`docs/diagnostic-report.md`). It will only ever print on your screen; you decide what to paste.

## Pull requests

- AI-assisted changes are welcome. **You are responsible for what you submit**: you read it, you ran what can be run, and you can explain it.
- Follow `AGENTS.md` (the same rules apply to people): offline sources, libraries with `-static`, every source edit explained and checked, releases only.
- A recipe you could not build says so in its header ("Not built yet").

## Licence

Recipes and tools are under the licence in this repository; packaged software keeps its own licence (stated in each recipe).
