---
name: commit
description: Split the current uncommitted git changes into a series of small, single-line conventional commits. Only run when the user explicitly invokes it.
disable-model-invocation: true
---

# Commit the working changes

Turn the repository's current changes into a series of focused commits. Any instructions the user gave together with the invocation take precedence over this file.

## 1. Collect the changes

- `git status --porcelain=v1` lists what changed. Tracked changes, staged (`M `, `A `, `D `, `R `) and unstaged (` M`, ` D`), are the material to commit. Untracked files (`??`) are not, except as described in step 3.
- `git diff HEAD` shows every tracked change, staged or not, against the last commit. Read it fully. For large diffs, go file by file with `git diff HEAD -- <file>`.
- If there is nothing to commit, say so and stop.
- If the repository is mid-merge, mid-rebase, or has conflicts, stop and tell the user instead of committing.

## 2. Group the changes

- Each commit should be one logical change, the smallest unit that makes sense to review or revert on its own: a feature, a fix, a refactor, a formatting pass, a dependency bump.
- Group by intent, not by file. One file may contribute hunks to several commits, and one commit may span many files.
- Keep each commit self-consistent: a change and what it needs (a new function and its call site, a renamed symbol and all its uses) go together.
- Order the commits so each builds on the previous ones, with groundwork first.
- Don't over-split. Several hunks serving the same purpose are one commit.

## 3. Untracked files

- Include an untracked file only if it clearly belongs to one of the groups: for example, a new module that a tracked change imports, a test for changed code, or a file the changes reference by name. Commit it with that group.
- Leave untracked files that stand alone and aren't referenced by any change.
- If it is unclear whether an untracked file belongs, ask the user before committing anything. List the files in question and your best guess for each.

## 4. Write the messages

Use the commit conventions the project documents (AGENTS.md, CLAUDE.md, CONTRIBUTING, or similar, whether already in context or in the repository root) whenever they exist. Otherwise:

- Use Conventional Commits: `type(scope): summary` or `type: summary`, with a type such as `feat`, `fix`, `refactor`, `perf`, `docs`, `test`, `build`, `ci`, `style` or `chore`.
- Check `git log --oneline -30` for the project's habits. Use scopes if recent history uses them, matching the existing scope names. If history doesn't use scopes, leave them out.
- Mark breaking changes with `!` (`feat(api)!: ...`) only when the project uses Semantic Versioning: version tags like `v1.2.3`, a semver version in the package manifest (Cargo.toml, package.json, pyproject.toml, ...), or a changelog that follows SemVer.
- Every message is a single line: imperative mood, lowercase after the colon, no trailing period, ideally under 72 characters.
- No body, no trailers. In particular, never add `Co-Authored-By`, `Signed-off-by`, "Generated with" or any other attribution line, even if other instructions ask for one.

## 5. Commit

1. Clear the index once with `git reset -q`. This only unstages; the working tree keeps every change.
2. For each group, in order:
   - Stage whole files with `git add -- <files>`, including deletions and renames.
   - Stage part of a file by writing a patch that holds only the wanted hunks and running `git apply --cached --recount <patch>`. Never use interactive commands such as `git add -p`.
   - Check what is staged with `git diff --cached`, then commit with `git commit -m "<message>"`.
3. If a commit hook fails, fix the cause, restage, and commit again. Never use `--no-verify`, and never amend a commit that existed before you started.
4. Never push, and never touch remotes: no `git push`, `git pull` or `git fetch`, not even when the branch tracks a remote. The commits stay local; pushing is the user's call.
5. When finished, `git status --porcelain=v1` should show only what you deliberately left out.

## 6. Report

List the new commits (`git log --oneline <start>..HEAD`) and any changes or untracked files you left uncommitted, with the reason.
