
Behavioral guidelines to reduce common LLM coding mistakes. Merge with project-specific instructions as needed.

**Tradeoff:** These guidelines bias toward caution over speed. For trivial tasks, use judgment.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

## 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

---

**These guidelines are working if:** fewer unnecessary changes in diffs, fewer rewrites due to overcomplication, and clarifying questions come before implementation rather than after mistakes.

# Repository Guidelines

## Project Structure & Module Organization
This repository is currently a clean bootstrap: only Git metadata is present, and no application code, tests, or assets have been added yet. As the project grows, keep the top level predictable:

- `src/` for production code, grouped by feature or domain.
- `tests/` for automated tests that mirror `src/` paths.
- `assets/` for static files such as images, fixtures, or sample data.
- `docs/` for design notes, architecture decisions, and onboarding material.

Prefer small, focused modules and avoid mixing app logic, scripts, and test helpers in the same directory.

## Build, Test, and Development Commands
No build, test, or local run commands are configured yet. When introducing tooling, expose a small, standard command set and document it in the relevant manifest (`Makefile`, `package.json`, `Cargo.toml`, etc.). Recommended conventions:

- `make dev` or `npm run dev` - start the local development environment.
- `make test` or `npm test` - run the full automated test suite.
- `make lint` or `npm run lint` - run formatting and static checks.

Until tooling exists, use `git status` and `git diff` to verify changes before opening a PR.

## Coding Style & Naming Conventions
Use 2 spaces for Markdown, YAML, and JSON; use language-standard formatting for any new runtime introduced. Name files and folders consistently:

- `kebab-case` for directories and asset files.
- `snake_case` for scripts when appropriate.
- `PascalCase` only for types, classes, or components in languages that use them.

Adopt an autoformatter and linter with the first language/toolchain added, and commit their config with the code.

## Testing Guidelines
Add tests alongside the first feature. Mirror source paths inside `tests/`, and name tests after behavior, such as `token_parser_test` or `auth.spec.ts`. Aim for meaningful coverage on new code, especially core business logic and boundary cases.

## Commit & Pull Request Guidelines
The repository has no commit history yet, so start with clear, imperative commit messages such as `Add initial project scaffold` or `Create token validation tests`. Keep commits focused and small.

PRs should include:

- a short description of what changed and why,
- linked issue or task reference when available,
- test notes or verification steps,
- screenshots only for UI-related changes.

## Configuration & Security
Do not commit secrets, tokens, or local `.env` files. Provide redacted examples like `.env.example` and document required variables in `docs/` or the project README once those files exist.
