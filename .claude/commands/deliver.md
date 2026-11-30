---
description: Deliver an OpenSpec change end to end (implement, review, test, PR, babysit)
argument-hint: <change-name>
allowed-tools: Bash, Read, Grep, Glob, Skill, Agent
---

Deliver the OpenSpec change `$ARGUMENTS`. You are the orchestrator: you coordinate subagents and run git/gh yourself; you do not write application code.

## 0. Preconditions

- `openspec/changes/$ARGUMENTS/` exists with `proposal.md`, delta specs, `design.md` and `tasks.md`. If not, stop and tell the user to run `openspec-propose` first.
- Run `openspec validate $ARGUMENTS`. Stop on errors.
- You are on a feature branch (`git switch -c feat/$ARGUMENTS` from an up-to-date `main` if needed), never on `main`.

## 1. Implement

Invoke the `implementer` agent with the change name and the unchecked tasks from `tasks.md`, in small batches that each leave `bin/ci` green. Commit after each batch (English message, Co-Authored-By trailer as configured). Repeat until all tasks are ticked.

## 2. Review

Run the two reviewers **in parallel**, in one message, each on `git diff origin/main...HEAD`:
`review-consistency`, `review-quality`.

Collect their findings. If any verdict is `CHANGES REQUESTED`, merge the findings into one fix list (drop duplicates, resolve contradictions with `AGENTS.md` and `docs/architecture.md` first) and pass it to `implementer`. Re-run only the reviewers that raised blockers or majors. Stop after 3 rounds and ask the user how to proceed.

### Backlog

Findings you decide not to fix in this PR (minor or nit items, or out of scope) are not lost: add each one to `docs/improvements.md` as a new `IMP-NNN` entry (format in that file) and commit it in this PR. Mention the new entries in the PR body. Do not add findings you fixed.

## 3. Test

Run `local-tester` for the change. Bugs it reports go back to `implementer` as a fix list.

## 4. PR

1. Run `bin/ci` yourself and confirm it passes.
2. Push the branch and open a PR with `gh pr create`. Title and body in English: what changed, link to the OpenSpec change, how it was verified, review summary. Use the `mattpocock-skills:pr` skill for the body.
3. Run `pr-babysitter` on the PR. If it returns `NOT READY`, pass its fix list to `implementer`, push, and repeat. CI failures, conflicts and comments will also wake the session through Auto-fix when enabled.

## 5. Finish

When `pr-babysitter` returns `READY TO MERGE`, report to the user (in Polish, in chat) with the PR link and a short summary. **Do not merge.** Merge only when the user explicitly says so. After the merge, suggest `openspec-archive-change`.

## Rules

- Everything written to the repo and to GitHub is in English.
- Never skip `bin/ci` or disable lint rules to get green.
- Reviewers, the local tester and the babysitter are read-only; only `implementer` edits application code.
