"""Which of the candidates exist on Hugging Face: search by name, then size of a 4-bit GGUF, licence, date."""
import json
import sys
import urllib.parse
import urllib.request

TERMS = sys.argv[1:]


def get(url):
    with urllib.request.urlopen(url, timeout=30) as r:
        return json.load(r)


for term in TERMS:
    try:
        hits = get(f"https://huggingface.co/api/models?search={urllib.parse.quote(term)}&sort=downloads&direction=-1&limit=6")
    except Exception as e:
        print(term, 'ERROR', e)
        continue
    print(f'== {term}: {len(hits)} hits')
    for h in hits:
        mid = h['id']
        try:
            d = get(f"https://huggingface.co/api/models/{mid}?blobs=true")
        except Exception:
            continue
        q4 = [(s['rfilename'], round(s.get('size', 0) / 1e9, 1)) for s in d.get('siblings', []) if s['rfilename'].endswith('.gguf') and ('Q4_K_M' in s['rfilename'] or 'IQ2_M' in s['rfilename'] or 'Q4_0' in s['rfilename'])][:3]
        lic = (d.get('cardData') or {}).get('license')
        print(f"  {mid} | {lic} | {d.get('lastModified', '')[:10]} | downloads {d.get('downloads')} | {q4}")
