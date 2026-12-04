#!/bin/bash
# variant.sh <name> <git ref of the sidebar>: an isolated copy to measure that version, whatever the others do.
set -e
F=/root/projects/hivey-finetune
S=/root/projects/hivey-browser/.claude/worktrees/ui-aura-security/third_party/hivey-ai-sidebar
V=$F/variants/$1
rm -rf "$V"
mkdir -p "$V/sidebar" "$V/results"
git -C "$S" archive "$2" src bench scripts | tar -x -C "$V/sidebar"
cp $F/run.mjs $F/hardbench.mjs $F/heldout3.mjs $F/heldout-units.mjs $F/heldout-units2.mjs "$V/"
echo "$1 = $(git -C "$S" rev-parse --short "$2")"
