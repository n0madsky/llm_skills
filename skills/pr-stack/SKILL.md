---
name: pr-stack
description: Split a large GitHub pull request or branch into reviewable PRs. Use to plan, publish, thread, restack, or land a stack of dependent PRs.
---

# Split a change into pull requests

Stack two PRs only when the second needs the first. A child PR targets its parent's branch, not the final integration branch. For an existing stack, verify the chain and resume at the requested step. Do not recreate it.

**Plan only means no writes**, even for an existing stack. For other requests, verify permissions before each change. Treat commits, rebases, pushes, remote rewrites, PR creation and edits, merges, and deletion as separate actions. Ask only for missing authority.

## Identify the source

1. Confirm the repository, original PR or branch, and actual target branch. For a PR, use its target `OWNER/REPO` as `repo` and its number as `pr`:

   ```sh
   gh pr view "$pr" -R "$repo" --json baseRefName,baseRefOid,headRefName,headRefOid,headRepository,headRepositoryOwner,isCrossRepository,state,body,reviewDecision,url
   ```

2. Record the target tip as `base` and the source head as `source`. Use full commit IDs, not moving names. For each local branch, set `ref` to its full name (`refs/heads/...`) and run `git rev-parse --verify "$ref^{commit}"`. Offline, report the local IDs and mark GitHub status unverified.
3. Verify both commits locally. Record the single result of `git merge-base --all "$base" "$source"` as `start`. If the history or repository identity is unclear, ask before proceeding. For a fork, verify where each proposed base and head can exist.
4. For an existing stack, repeat the lookup for each affected PR. Match each child base to its parent's head branch and repository. Stop on gaps or ambiguous matches. Resume the requested operation without splitting again.
5. For a new split, read `git diff "$start" "$source"` and the relevant review feedback. Trace dependencies across files, commits, tests, and deployment steps. Identify the repository's build and test commands.

## Plan the split

- List the changes a reviewer can judge separately. Give each change one reviewer question. Keep the tests and fixtures that prove the answer with that change.
- Ask: Can this change build, pass its checks, and land safely without the preceding change? If yes, target the earliest branch it actually needs. Independent changes are sibling PRs against the integration branch.
- If a slice needs a later slice, move the prerequisite earlier or combine them. Do not invent scaffolding to force a split. Ask about unclear dependencies.
- For an empty diff, report no work. For one coherent change, recommend one PR. Do not split by file count, line count, or commit boundaries.

Show one table in review order: branch, base, reviewer question, behavior, reason for the dependency, and checks. Assign every source change and test exactly once. Add PR numbers, commit IDs, and verification status as they become available.

Present the split before edits. For a plan-only request, stop here.

## Example: split one mixed commit

A PR against `main` adds storage, connects the API to it, and corrects a CLI message. The source includes an in-memory store and tests for each change.

| Branch | Base | Reviewer question | Change and dependency | Checks |
|---|---|---|---|---|
| `store-contract` | `main` | Does the memory store satisfy the interface? | Define the interface and implement it in memory. No database needed. | Contract suite against memory |
| `db-store` | `store-contract` | Does the database behave the same way? | Implement the interface in the database. Reuse the contract suite. | Database adapter tests and contract suite against the database |
| `api-wiring` | `db-store` | Does the API use the new backend? | Connect the API only after the backend exists. | API integration tests |
| `typo-fix` | `main` | Does the CLI print the correct message? | Fix the unrelated typo and expected output. | CLI output test |

Keep the existing API path intact until `api-wiring`. If only the database can run the contract tests, combine the first two rows. Do not add a memory store that the source lacks.

## Build and verify each slice

1. Recheck the source and target IDs. If either changed, reconcile the plan first. Preserve the original branch and PR. Verify ownership and clean status in isolated worktrees. Stop on a branch or path collision.
2. Create each root branch at `start`, not at a newer target tip. Create each child at its verified parent tip. Record this starting ID as `parent` for the slice.
3. For a cohesive commit, select its ID from `git log "$start..$source"`. Verify its diff before you cherry-pick it. For a mixed commit, copy only the assigned changes from `source`:
   - For a path owned entirely by the slice, substitute its repository-relative path in `git restore --source="$source" --staged --worktree -- path`.
   - For a shared file, compare the parent with the source. Apply only the assigned hunks to the parent version. Stage that file with `git add -- path`. Never copy later changes into the test checkout.
   - Inspect `git diff --cached`, `git diff`, and `git status --short`. Require only the intended staged changes and no unrelated files. Commit the slice with permission.
4. Record `git rev-parse HEAD` as `tip`. Review `git diff "$parent...$tip"` against the row, not against the default branch. Run the build and relevant tests on that exact tip. Stop on conflicts, scope drift, failed checks, or an unsafe intermediate state.

## Prove the split preserved the source

Before any base update, get the expected tree ID with `git rev-parse "$source^{tree}"`. Use the recorded top commit of the chain as `top`. If all PRs are independent, use one root tip as `top` and treat the rest as siblings.

- No siblings: compare `git rev-parse "$top^{tree}"` with the expected ID.
- One sibling: use its recorded tip as `sibling`. Run `git merge-tree --write-tree "$top" "$sibling"`. Require exit 0 and the expected tree ID.
- More siblings: use a disposable checkout at `top` with permission for temporary commits. Merge each remaining tip in turn with `git merge --no-ff --no-edit` and its ID. Require clean status after each merge. Compare `git rev-parse 'HEAD^{tree}'` with the expected ID. Never publish these verification commits.

Stop before publication if the proof is incomplete or the IDs differ. For example, a missing CLI expectation changes the tree. A misplaced CLI fix in `api-wiring` can pass tree equality but must fail the scope review.

## Restack after a base update or review fix

Use this procedure to update roots to the current integration tip before publication, or to propagate a parent change. Update only affected branches. A fix to `store-contract` affects `db-store` and then `api-wiring`, not `typo-fix`.

1. Before the first change, record **all** affected branch names, local heads, remote heads, parent tips, and old fork points. Keep the old IDs until verification. For each published branch, verify that its pre-rewrite local head contains the saved remote head. Stop if remote work is missing locally. A lease alone cannot protect those commits.
   - The fork point is the last parent commit included in the child. If the parent advanced from P1 to P2, the fork can still be P1. Never infer it from a replacement parent after a rewrite or squash.
2. Work from the lowest affected branch up. For a new root, the old fork is `start` and the new parent is the integration tip. Use the branch name as `child`, its saved fork ID as `fork`, and its new parent's verified tip ID as `new_parent`. Verify the worktree is clean and the child still matches its saved head. Require `git merge-base --is-ancestor "$fork" "$child"` to exit 0. Inspect `git log --oneline "$fork..$child"` for only the intended linear series. Stop on missing evidence, unexpected movement, or ambiguous history.
3. If replay is necessary, run `git rebase --no-update-refs --onto "$new_parent" "$fork" "$child"` in the child's own worktree. This keeps Git from moving other branches during the rebase. Stop on conflicts or unexpected dropped commits. Do not touch descendants until this row passes.
4. Use the saved child head as `old_head`. Inspect `git range-diff "$fork..$old_head" "$new_parent..$child"` for lost or changed patches. Review the new parent-to-child diff against the original scope. Stop on unexplained differences. Repeat the build and tests. Record the new tip for the next child. After a base change, the old source tree is no longer the expected result.

## Publish from the bottom up

For a new split, recheck the original source and integration tip. Stop if the source changed. If the integration tip advanced, restack and repeat the affected checks first. Leave the original PR open unless the user authorizes a change.

For each row, use its base branch as `target` and its head branch as `branch`.

1. Verify the Git remote and GitHub repository. For forks, confirm GitHub supports the intended base and head before any write. Use the [remote checks](#remote-checks-and-recovery) before each push or PR creation. Stop on an unexpected branch, missing published branch, or ambiguous PR. Resolve a mismatched PR base before publication.
2. Verify the target tip still matches the tested parent. Push only the approved head to its explicit destination. Prefer a normal push. For an authorized rewrite, set `expected` to the saved pre-rewrite remote ID. Require `--force-with-lease="refs/heads/$branch:$expected"`. Never replace `expected` after a rejected push. Reconcile the remote changes first. Verify the resulting remote ID.
3. Reuse the matching open PR. For a new same-repository draft, set `title` to a concise summary of the slice. Supply the reviewer question, scope, dependencies, and test results on standard input:

   ```sh
   gh pr create -R "$repo" --draft --base "$target" --head "$branch" --title "$title" --body-file -
   ```

4. Record the number as `pr`. Repeat the remote checks after creation. Verify the PR state, base and head names, repositories, and IDs with `gh pr view`. Compare `gh pr diff "$pr" -R "$repo"` with the intended slice. Do not publish a descendant until the parent is verified.

## Thread the descriptions

After verification, list the dependent PRs in review order in each description. Mark the current row. Keep independent siblings separate. For example, in the database PR:

```markdown
<!-- pr-stack:start -->
Review order: #124 Store contract → #125 Database (this PR) → #126 API wiring
<!-- pr-stack:end -->
```

Replace only one valid marker pair and its contents. Append the block only if neither markers nor an existing stack list are present. Stop on incomplete, duplicate, reversed, or ambiguous sections. Preserve all author text outside the block.

Skip identical bodies. Reread the body just before the edit. If it changed, stop and reconcile. Supply the complete updated body to `gh pr edit "$pr" -R "$repo" --body-file -` via standard input. Read it back and verify the result. This does not eliminate the race with concurrent edits.

## Land one PR at a time

1. Start with the lowest unmerged PR that targets the integration branch. Save descendant boundaries before the merge. Set `pr` to that PR's number. With permission, mark the draft ready. Verify the actual base, approvals, and reviewed head ID. Inspect `gh pr checks "$pr" -R "$repo" --required` against the repository policy. Pending checks are not passes.
2. Use the reviewed ID as `reviewed`. For an authorized merge, use `gh pr merge "$pr" -R "$repo" --match-head-commit "$reviewed"`. Outside a required merge queue, append the approved strategy (`--merge`, `--squash`, or `--rebase`). If the strategy is unclear, ask. Never bypass protections or request automatic branch deletion. **Queued is not merged.** Wait for GitHub to report `MERGED` before changing children.
3. Verify the merged head matches `reviewed`. If there are no children, proceed to cleanup. Otherwise verify the current integration tip and each direct child's actual base. Stop if a child closed or moved unexpectedly.
4. If the merged head is an ancestor of the integration tip, avoid unnecessary rewrites. After a squash or rewrite, restack only the child's commits from the saved boundary onto the verified integration tip. For example, after a squash of `store-contract`, replay `db-store` without the contract commits. Then update `api-wiring` onto the new database tip.
5. Set `pr` to the direct child's number and `target` to the integration branch. If the child still targets the merged branch, get permission to retarget it. Run `gh pr edit "$pr" -R "$repo" --base "$target"` and verify the new base. Skip the edit if GitHub already retargeted it. Keep more distant descendants on their immediate parents.
6. Publish any changed heads in dependency order. Recheck each affected diff, reviews, and CI against the final base and head. Refresh links before the next merge.
7. Before any authorized deletion, verify ownership, preservation of unique work, and that no open PR still targets the branch. Report the actual stack, remaining checks, and retained branches and worktrees.

## Remote checks and recovery

- Set a 120-second command limit. Retry a transient read failure once after five seconds. Respect a longer rate limit or report when to resume. Do not retry access failures. Discard partial responses.
- For the verified Git remote `remote` and branch name `branch`, use `git ls-remote --exit-code --refs "$remote" "refs/heads/$branch"`. Match the exact ref and ID. Exit 2 means no matching ref. Other failures leave the state unknown.
- For the head owner `owner`, query every page and all PR states in the target repository:

  ```sh
  gh api --method GET --paginate --slurp "repos/$repo/pulls" -f state=all -f "head=$owner:$branch"
  ```

  Match the head repository, branch, ID, and base. Verify any existing PR's identity before updating it. Do not mistake a closed or merged PR for an open draft. Before branch deletion, query all pages with `state=open` and `base=$branch` **instead of** the head filter. Stop if any dependent PR remains or the lookup is incomplete.
- After a timeout or failed write, inspect the exact remote ref or PR body, base, head, and state as applicable. Reuse a verified result. An empty lookup alone cannot prove that a timed-out creation failed. If the outcome is unknown, stop and record the last verified step. Refresh the evidence before resuming. Retry a confirmed transient failure at most once, with unchanged preconditions and permission.
