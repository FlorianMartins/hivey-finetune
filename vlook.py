"""Per variant and model: how often gather is called, and which hard tasks fail (runs failed of 3)."""
import json
from collections import Counter
from pathlib import Path

V = Path('/root/projects/hivey-finetune/variants')
for variant in ('main', 'thispage', 'grounding', 'notebook'):
    for model in ('ft4', 'moe2'):
        fails, gathers, tasks_with = Counter(), 0, 0
        for i in (1, 2, 3):
            d = json.loads((V / variant / 'results' / f'hard-{model}-{i}.json').read_text())
            for r in d['results']:
                n = r['actions'].count('gather')
                gathers += n
                tasks_with += n > 0
                if not r['pass']:
                    fails[r['id'].replace('x-', '')] += 1
        print(f"{variant:10} {model:5} gather calls {gathers} in {tasks_with} task runs | fails {dict(sorted(fails.items(), key=lambda kv: -kv[1]))}")
