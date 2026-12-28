---
name: rpe-review-code
description: Review an implementation, local changes or a pull request for correctness, regressions and merge readiness. Use for standalone code reviews and RPE phase 6.
---

# Review code

Does the implementation meet the requested behavior? Default to findings in the conversation. Review the whole change, not only the latest fix.

## Establish the target

- For a PR, verify its base branch and head commit. Review the diff from their merge base to that head. For a stacked PR, use its actual parent, not the default branch.
- For local work, identify the intended base. Include relevant committed, staged, unstaged and new files.
- Before tests or edits, verify that the checkout matches the review target. Do not attribute results from a different revision or unrelated local changes to the PR.
- If remote access fails, name the local revision and missing evidence. Do not infer current PR or CI status from local data. If the target remains ambiguous, ask before proceeding.

## Trace behavior

1. Map each requirement to its entry point, callers and observable result. Verify that the intended build and configuration use the changed code. Look for unintended changes outside the approved scope.
2. Compare the design with existing helpers, libraries and repository conventions. Identify unnecessary work before proposing new abstractions.
3. Trace the normal path and adjacent failure paths. Consider boundaries, cancellation, resource lifetime, security, compatibility and supported platforms where relevant. For network calls, inspect timeouts, partial responses and the effect of retrying after an uncertain result.
4. Verify that tests protect observable behavior and fail for the relevant regression. Flag timing-dependent assertions, duplicate coverage and tests that pass without exercising the change.
5. Before you run checks, inspect unfamiliar scripts for side effects. Isolate tests from active profiles, shared data and services. If you cannot isolate a check safely, skip it and report it as unverified.
6. Run permitted repository and acceptance checks on the intended target. Distinguish observed behavior from builds, mocks and inspection. Report unavailable checks and their impact.

## Repair only within scope

Verify repair scope against the latest user instructions. Honor valid approvals without asking again. Without permission to fix the target, report findings only. Review or repair alone never authorizes a commit, push, merge or cleanup.

- Reuse the current workstream and its authorized branch and worktree. Verify the checkout and ownership before edits. If either is unclear, pause edits. Do not start another workstream for a review.
- Fix only in-scope defects. For each behavioral fix, add a focused regression test. Verify that it catches the original failure and passes after the fix. Report any limits on that proof.
- After an interrupted push or other external action, verify its outcome before any retry. If the outcome remains unknown, stop that action.
- Recheck affected paths, then review the whole result once more. Unless an approved limit differs, stop after two repair attempts per blocker. Report the remaining failure and one next check.

## Report readiness

Lead with blockers, then other defects. For each, give the file and line, triggering condition, consequence and smallest correction. Distinguish fixed defects from remaining issues. Keep optional suggestions separate. State the reviewed revision, checks, gaps and verdict. Missing required proof blocks readiness. Optional advice alone does not. Leave phase transitions to the caller.
