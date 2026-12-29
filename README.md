# llm_skills

Agent skills for LLM coding assistants (Psi, pi, Claude Code, Codex). Each directory
under `skills/` is one skill with a `SKILL.md` file.

## Skills

| Skill | Purpose |
|-------|---------|
| `rpe` | Research → Plan → Execute → Review workflow with explicit approval gates. |
| `rpe-review-plan` | Find missing decisions, dependencies and acceptance checks before execution. |
| `rpe-review-code` | Review local changes or a pull request for defects, regressions and merge readiness. |
| `pr-stack` | Split a large PR into reviewable changes and maintain the stack through merge. |

## Plan a PR stack with Psi

```text
/skill:pr-stack Split PR #123 into smaller PRs. Plan only.
```

The plan lists each PR’s base, scope, dependencies, and checks. Independent
changes target the integration branch instead of the preceding PR.

## Review with Psi

RPE uses the plan skill in phase 4 and the code skill in phase 6 when available.
You can also request a review directly:

```text
/skill:rpe-review-plan
/skill:rpe-review-code PR #105
/skill:rpe-review-code Fix defects in the current diff and add regression tests. Do not commit or push.
```

Both skills reuse the current workstream. Without permission to make repairs,
they report findings only. A ready verdict does not authorize execution or a merge.

## Install

Link all skills into your agent directories:

```bash
git clone https://github.com/n0madsky/llm_skills.git
cd llm_skills
./install.sh
```

This links every skill into `~/.claude/skills`, `~/.codex/skills`, and
`~/.pi/agent/skills`. Override the codex and pi roots with `CODEX_HOME` and
`PI_CODING_AGENT_DIR`. Restart the agent to load the skills.

## Verify the skills

Run `./test.sh` from the checkout. It runs the installer in a temporary home,
verifies all three sets of skill links and checks the RPE review references.
It does not change your active profiles or call a model.
