"""One line a model: bench (total, agent), then each test's three runs. summary.py <name>..."""
import json
import sys
from pathlib import Path

R = Path('/root/projects/hivey-finetune/results')
for name in sys.argv[1:]:
    out = [name]
    bench = sorted((R / f'bench30-{name}').glob('[123].json'))
    if bench:
        tot, ag, err = [], [], 0
        for f in bench:
            d = json.loads(f.read_text())
            tot.append(d['passed'])
            ag.append(sum(1 for x in d['results'] if x['pass'] and x['id'].startswith('agent')))
            err += sum('HTTP' in str(x.get('why')) or 'fetch failed' in str(x.get('why')) for x in d['results'])
        out.append(f'bench {tot} agent {ag} errors {err}')
    for test in sys.argv[0:0] or ['heldout3', 'heldout-units', 'heldout-units2', 'hardbench']:
        runs = []
        for i in (1, 2, 3):
            f = R / f'{name}-{test}-{i}.json'
            if f.exists():
                d = json.loads(f.read_text())
                runs.append(f"{d['passed']}/{d['total']}")
        if runs:
            out.append(f'{test} {runs}')
    print(' | '.join(out))
