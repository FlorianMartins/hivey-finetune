"""The hard bench's failures of one run: what was wanted, what was done, what was answered."""
import json
import sys
from pathlib import Path

d = json.loads(Path(f'/root/projects/hivey-finetune/results/{sys.argv[1]}.json').read_text())
print(d['passed'], '/', d['total'], d['seconds'], 's')
for r in d['results']:
    if not r['pass']:
        print(f"\n{r['id']} | wanted: {r['why']} | {r['actions'][:12]}")
        print('   ', r['answer'][:int(sys.argv[2]) if len(sys.argv) > 2 else 420].replace('\n', ' / '))
