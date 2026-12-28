#!/usr/bin/env bash
set -euo pipefail

unset CDPATH
cd "$(dirname "$0")"
root=$PWD
sandbox=$(mktemp -d "$root/.review-test.XXXXXXXX")
trap 'rm -rf "$sandbox"' EXIT

# Exercise the real installer without inheriting any agent's configured home.
env -i PATH="$PATH" HOME="$sandbox" CODEX_HOME="$sandbox/codex" \
	PI_CODING_AGENT_DIR="$sandbox/pi" bash ./install.sh >/dev/null

for dir in "$sandbox/.claude/skills" "$sandbox/codex/skills" "$sandbox/pi/skills"; do
	for name in rpe rpe-review-plan rpe-review-code; do
		file="$dir/$name/SKILL.md"
		if [[ ! "$file" -ef "$root/skills/$name/SKILL.md" ]] || ! grep -Fxq "name: $name" "$file"; then
			echo "Wrong or missing installed skill: $file" >&2
			exit 1
		fi
	done
done

# A valid link in the wrong phase sends the reviewer to the wrong checklist.
check_phase() {
	local phase=$1 name=$2 heading='' line
	while IFS= read -r line; do
		case "$line" in
			'#'*) heading=$line ;;
			*"(../$name/SKILL.md)"*)
				if [[ "$heading" == "### $phase."* ]]; then
					return 0
				fi
				;;
		esac
	done < "$sandbox/pi/skills/rpe/SKILL.md"
	echo "Missing link to $name in RPE phase $phase" >&2
	return 1
}

check_phase 4 rpe-review-plan
check_phase 6 rpe-review-code
