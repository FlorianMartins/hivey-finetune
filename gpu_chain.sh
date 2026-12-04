#!/bin/bash
# On the card, while the hard bench is written: Gemma 4's MoE measured properly, then ft4's recipe on Agents-A1-4B.
cd /root/projects/hivey-finetune || exit 1
M=/root/projects/hivey-local-ai-cache/models
all() { # file name
  bash bench30.sh "$1" "$2"
  for t in heldout3 heldout-units heldout-units2; do
    bash measure.sh "$1" "$2-$t" "$t.mjs" --lean | grep -E "^$2" | head -3
    grep -c "HTTP [0-9]\|fetch failed" results/$2-$t-1.log | sed "s/^/  api errors run1: /"
  done
}
echo "=================== Gemma 4 26B-A4B, 2 bits"
venv/bin/hf download unsloth/gemma-4-26B-A4B-it-GGUF gemma-4-26B-A4B-it-UD-IQ2_M.gguf --local-dir $M 2>&1 | tail -1 | cut -c1-100
all "$M/gemma-4-26B-A4B-it-UD-IQ2_M.gguf" m-gemma4moe
echo "=================== Agents-A1-4B with ft4's recipe"
venv/bin/hf download InternScience/Agents-A1-4B --local-dir base/Agents-A1-4B 2>&1 | tail -1 | cut -c1-100
export BASE=base/Agents-A1-4B
venv/bin/python prepare.py data/mix4.jsonl data/prepared-mix4-a1 2>&1 | grep -E "^(train|valid)|Error" | cut -c1-140
MEASURE_TASKS=heldout3.mjs DATA=data/prepared-mix4-a1 bash trial.sh a1ft 1e-4 0 2>&1 | grep -E "a1ft-|left out|FAIL|THE TEST|TRAINING" | cut -c1-200
[ -f models/a1ft/Q4_K_M.gguf ] && all "$PWD/models/a1ft/Q4_K_M.gguf" m-a1ft
echo GPU_CHAIN_DONE
