#!/bin/bash
# The hard bench once, with the best model on the processor (the card is busy): to read every failure by hand.
cd /root/projects/hivey-finetune || exit 1
NAME=${1:-hb-cpu}
/opt/llm/llama.cpp/build/bin/llama-server --host 127.0.0.1 --port 18773 --model /root/projects/hivey-local-ai-cache/models/Qwen3.6-35B-A3B-UD-Q3_K_XL.gguf --parallel 3 --ctx-size 98304 --jinja -ngl 0 -t 24 > results/$NAME-server.log 2>&1 &
S=$!
for _ in $(seq 1 200); do curl -sf http://127.0.0.1:18773/health >/dev/null && break; sleep 3; done
node run.mjs --tasks hardbench.mjs --as "$NAME" --jobs 3 --lean --timeout 900 --url http://127.0.0.1:18773/v1 > results/$NAME.log 2>&1
kill $S; wait $S 2>/dev/null
tail -1 results/$NAME.log
grep FAIL results/$NAME.log | cut -c1-150
