#!/bin/bash
# vmeasure.sh <variant> <gguf> <model name> [server args]: the sidebar's bench and the hard bench in that variant.
# RUNS (default 6) runs of each, three at a time. Six, not three: with the local 4B a three-run sum moved by up to
# 8 points between two measures of the SAME code (2026-12-05), and a change was nearly blamed for it.
V=/root/projects/hivey-finetune/variants/$1; GGUF=$2; NAME=$3; EXTRA=$4
RUNS=${RUNS:-6}
BIN=/opt/llm/llama.cpp/build/bin/llama-server
used=$(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits)
if [ "$used" -gt 2000 ]; then echo "CARD TAKEN: $used MiB"; exit 1; fi
cd "$V" || exit 1
"$BIN" --host 127.0.0.1 --port 18774 --model "$GGUF" --parallel 3 --ctx-size 98304 --jinja -ngl 99 $EXTRA > "results/$NAME-server.log" 2>&1 &
SERVER=$!
for _ in $(seq 1 150); do curl -sf http://127.0.0.1:18774/health >/dev/null && break; sleep 2; done
batch() { # first run of the batch, command builder
  PIDS=""
  for i in $(seq "$1" $(( $1 + 2 > RUNS ? RUNS : $1 + 2 ))); do
    "$2" "$i" &
    PIDS="$PIDS $!"
  done
  wait $PIDS
}
bench() { (cd sidebar && node scripts/bench.mjs --root "$V/sidebar" --as "$NAME-$1" --url http://127.0.0.1:18774/v1 --model "$NAME" --level none --lean --out "$V/results/bench-$NAME-$1.json" > "$V/results/bench-$NAME-$1.log" 2>&1); }
hard() { node run.mjs --tasks hardbench.mjs --as "hard-$NAME-$1" --model "$NAME" --lean --url http://127.0.0.1:18774/v1 --out "$V/results/hard-$NAME-$1.json" > "results/hard-$NAME-$1.log" 2>&1; }
for start in $(seq 1 3 "$RUNS"); do batch "$start" bench; done
for start in $(seq 1 3 "$RUNS"); do batch "$start" hard; done
kill $SERVER; wait $SERVER 2>/dev/null
python3 - "$V/results" "$NAME" "$1" "$RUNS" <<'EOF'
import json, sys
from pathlib import Path
R, name, variant, runs = Path(sys.argv[1]), sys.argv[2], sys.argv[3], int(sys.argv[4])
b = [json.loads((R / f'bench-{name}-{i}.json').read_text()) for i in range(1, runs + 1)]
h = [json.loads((R / f'hard-{name}-{i}.json').read_text()) for i in range(1, runs + 1)]
agent = [sum(1 for x in d['results'] if x['pass'] and x['id'].startswith('agent')) for d in b]
err = sum('HTTP' in str(x.get('why')) or 'fetch failed' in str(x.get('why')) for d in b + h for x in d['results'])
secs = [round(sum(x['seconds'] for x in d['results']) / len(d['results'])) for d in h]
mean = lambda xs: round(sum(xs) / len(xs), 1)
print(f"{variant:10} {name:8} bench {[d['passed'] for d in b]} mean {mean([d['passed'] for d in b])} agent {agent} | hard {[d['passed'] for d in h]} mean {mean([d['passed'] for d in h])} of {h[0]['total']}, {secs} s a task | api errors {err}")
EOF
