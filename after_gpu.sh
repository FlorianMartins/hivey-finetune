#!/bin/bash
# Once the card is free: four versions of the sidebar, the agent 4B and the MoE, bench and hard bench.
F=/root/projects/hivey-finetune
M=/root/projects/hivey-local-ai-cache/models
while pgrep -f '[g]pu_chain.sh' > /dev/null; do sleep 60; done
for spec in "main:origin/main" "thispage:this-page" "grounding:grounding" "notebook:notebook"; do
  IFS=: read -r name ref <<< "$spec"
  bash $F/variant.sh "$name" "$ref"
done
for name in main thispage grounding notebook; do
  bash $F/vmeasure.sh "$name" "$F/models/ft4/Q4_K_M.gguf" ft4
  bash $F/vmeasure.sh "$name" "$M/Qwen3.6-35B-A3B-UD-IQ2_M.gguf" moe2
done
echo AFTER_GPU_DONE
