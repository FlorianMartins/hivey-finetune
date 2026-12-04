"""Agents-A1-4B and Gemma 4 26B-A4B: architecture, base, licence, files."""
import json
import urllib.request


def get(url):
    return json.load(urllib.request.urlopen(url, timeout=30))


for repo in ["InternScience/Agents-A1-4B", "unsloth/gemma-4-26B-A4B-it-GGUF"]:
    d = get(f"https://huggingface.co/api/models/{repo}?blobs=true")
    card = d.get('cardData') or {}
    print(repo, card.get('license'), card.get('base_model'), 'gated', d.get('gated'))
    print('  ', [(s['rfilename'], round(s.get('size', 0) / 1e9, 1)) for s in d['siblings']
                 if s['rfilename'].endswith(('.safetensors', '.jinja')) or 'IQ2_M' in s['rfilename'] or 'Q3_K_XL' in s['rfilename']][:12])
try:
    c = get("https://huggingface.co/InternScience/Agents-A1-4B/resolve/main/config.json")
    t = c.get('text_config') or c
    print(c.get('architectures'), c.get('model_type'), {k: t.get(k) for k in ('hidden_size', 'num_hidden_layers', 'vocab_size')})
except Exception as e:
    print('config', e)
