#!/bin/bash
# vmeasure.sh <variant> <gguf> <model name> [server args]: the sidebar's bench and the hard bench, three runs each, in that variant.
V=/root/projects/hivey-finetune/variants/$1; GGUF=$2; NAME=$3; EXTRA=$4
BIN=/opt/llm/llama.cpp/build/bin/llama-server
used=$(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits)
if [ "$used" -gt 2000 ]; then echo "CARD TAKEN: $used MiB"; exit 1; fi
cd "$V" || exit 1
"$BIN" --host 127.0.0.1 --port 18774 --model "$GGUF" --parallel 3 --ctx-size 98304 --jinja -ngl 99 $EXTRA > "results/$NAME-server.log" 2>&1 &
SERVER=$!
for _ in $(seq 1 150); do curl -sf http://127.0.0.1:18774/health >/dev/null && break; sleep 2; done
PIDS=""
for i in 1 2 3; do
  (cd sidebar && node scripts/bench.mjs --root "$V/sidebar" --as "$NAME-$i" --url http://127.0.0.1:18774/v1 --model "$NAME" --level none --lean --out "$V/results/bench-$NAME-$i.json" > "$V/results/bench-$NAME-$i.log" 2>&1) &
  PIDS="$PIDS $!"
done
wait $PIDS
PIDS=""
for i in 1 2 3; do
  node run.mjs --tasks hardbench.mjs --as "hard-$NAME-$i" --model "$NAME" --lean --url http://127.0.0.1:18774/v1 --out "$V/results/hard-$NAME-$i.json" > "results/hard-$NAME-$i.log" 2>&1 &
  PIDS="$PIDS $!"
done
wait $PIDS
kill $SERVER; wait $SERVER 2>/dev/null
python3 - "$V/results" "$NAME" "$1" <<'EOF'
import json, sys
from pathlib import Path
R, name, variant = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
b = [json.loads((R / f'bench-{name}-{i}.json').read_text()) for i in (1, 2, 3)]
h = [json.loads((R / f'hard-{name}-{i}.json').read_text()) for i in (1, 2, 3)]
agent = [sum(1 for x in d['results'] if x['pass'] and x['id'].startswith('agent')) for d in b]
err = sum('HTTP' in str(x.get('why')) or 'fetch failed' in str(x.get('why')) for d in b + h for x in d['results'])
secs = [round(sum(x['seconds'] for x in d['results']) / len(d['results'])) for d in h]
print(f"{variant:10} {name:8} bench {[d['passed'] for d in b]} agent {agent} | hard {[d['passed'] for d in h]} of {h[0]['total']}, {secs} s a task | api errors {err}")
EOF
