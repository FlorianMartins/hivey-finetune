#!/bin/bash
# The market's new candidates against what ships, on the same sidebar code: bench, final test, units.
cd /root/projects/hivey-finetune || exit 1
M=/root/projects/hivey-local-ai-cache/models
S=/root/projects/hivey-browser/.claude/worktrees/ui-aura-security/third_party/hivey-ai-sidebar
git -C "$S" fetch -q origin main
git -C "$S" checkout -q origin/main
git -C "$S" log -1 --format='sidebar %h %s' | cut -c1-90
bash sync_lean.sh | grep -c OK
venv/bin/hf download InternScience/Agents-A1-4B-Q4_K_M-GGUF Agents-A1-4B-Q4_K_M.gguf --local-dir $M 2>&1 | tail -1 | cut -c1-100
venv/bin/hf download unsloth/LFM2.5-8B-A1B-GGUF LFM2.5-8B-A1B-UD-Q4_K_M.gguf --local-dir $M 2>&1 | tail -1 | cut -c1-100
venv/bin/hf download mradermacher/Agents-A1-i1-GGUF Agents-A1.i1-IQ2_M.gguf --local-dir $M 2>&1 | tail -1 | cut -c1-100
for spec in "$PWD/models/ft4/Q4_K_M.gguf:m-ft4" "$M/Agents-A1-4B-Q4_K_M.gguf:m-a1-4b" "$M/LFM2.5-8B-A1B-UD-Q4_K_M.gguf:m-lfm25" "$M/Qwen3.6-35B-A3B-UD-IQ2_M.gguf:m-qwenmoe" "$M/Agents-A1.i1-IQ2_M.gguf:m-a1moe"; do
  IFS=: read -r file name <<< "$spec"
  echo "=================== $name"
  [ -f "$file" ] || { echo "MISSING $file"; continue; }
  bash bench30.sh "$file" "$name"
  for t in heldout3 heldout-units heldout-units2; do
    bash measure.sh "$file" "$name-$t" "$t.mjs" --lean | grep -E "^$name|errors|HTTP" | head -4
    grep -c "HTTP [0-9]\|fetch failed" results/$name-$t-1.log | sed "s/^/  api errors run1: /"
  done
done
echo MARKET_DONE
