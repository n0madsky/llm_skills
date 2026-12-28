---
name: rpe-review-plan
description: Review an implementation plan before execution. Verify feasibility, scope, milestone order and proof of success. Use for standalone plan reviews and RPE phase 4.
---

# Review a plan

Can another agent deliver the requested result without guessing? Identify the plan and revision from the request or current workstream. If the target is ambiguous, ask which plan to review. Compare it with the latest user decisions and research. Default to findings in the conversation. Do not implement the plan.

## Walk through the plan

1. **Goal.** Match each requested outcome to a milestone and an observable result on the intended target. Flag work that does not contribute to those outcomes.
2. **Evidence.** Verify assumptions against current callers, repository instructions and available tools. Compare the design with a simpler alternative that reuses existing code. Identify any missing evidence that could change the approach.
3. **First milestone.** Require the first milestone to prove the core result through the smallest end-to-end path on the intended target. A build or mock alone cannot prove user-visible behavior.
4. **Each milestone.** Assume a fresh session with only the documented prerequisites and previous outputs. Flag missing paths, commands, permissions or decisions. Verify that each step specifies its target, action, check and expected result.
5. **Failure paths.** Verify permissions, resource ownership, isolation and recovery. For network operations, distinguish a failed request from an unknown outcome. Require a way to verify state before a retry. Flag unbounded retries and unsafe cleanup.

## Correct the plan only within scope

Do not advance the current workstream to the next approval gate. Verify permission against the latest user instructions. Honor valid approval to correct the plan without asking again. Without that permission, report findings only. Do not create a new plan, branch or worktree for a review.

- Before edits, verify the plan path, revision and ownership. If any are unclear, pause edits.
- Correct only the authorized document. Increase the revision for substantive changes. Execution approval applies only to the reviewed revision. After a substantive change, require a new review and fresh `EXECUTE` approval before execution. Do not invent answers to open questions or treat a design choice as execution approval.
- Verify the corrected steps and their dependencies, then review the whole plan. Unless an approved limit differs, stop after two repair attempts per blocker. Report the remaining gap and one next check.

## Report readiness

For each finding, cite the plan section, evidence, consequence and smallest correction. Separate execution blockers from other defects and optional suggestions. Group unresolved decisions and explain what each answer changes.

State the revision, coverage, unverified assumptions and verdict. Missing feasibility evidence or an absent acceptance check blocks readiness. For checks that require implementation, require a method, milestone and pass criteria instead of results now. Optional improvements alone do not block execution. A ready plan is not approval to execute. Leave phase transitions to the caller. Review or repair alone never authorizes a commit, push, merge or cleanup.
