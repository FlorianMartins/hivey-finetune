# hivey-finetune

The local models of [Hivey Browser](https://github.com/FlorianMartins/hivey-browser)'s agent: how they are
trained, and the tests that decide whether one ships. The agent runs through the real code of
[HiveyAI-Sidebar](https://github.com/FlorianMartins/HiveyAI-Sidebar), on a simulated web where every answer is
checked against facts (what was submitted, visited, paid, played), never by a judge model.

## What ships

| Machine | Model | 30-task bench | Final test (12 unseen tasks) |
|---|---|---|---|
| 16 GB of RAM or more | Qwen3.6 35B-A3B, Unsloth UD-IQ2_M (11.5 GB, MoE, 3B active) | 27, 28, 30 | 12, 12, 12 |
| Less | **Hivey agent 4B** (this repo, release `models-1`, 2.7 GB) | 26, 24, 27 | 11, 11, 12 |
| For reference | Qwen3.8 27B, dense (12.2 GB) | 29, 30, 30 | 11, 12, 11 |
| For reference | Qwen3.5 4B, untouched | 23, 25, 21 | 10, 11, 10 |

Three runs at once each, RTX 3090, with the browser's agent tools. The final test is `heldout3.mjs`; three of its
checks rejected right answers (an outdated source cited as such, a price of another product near the word), and
the scores above count them right (`rescore3.py`; the test file itself was not changed after it was opened).

## What was learned

- Moving the work into the browser (pages with their actions, whole forms in one call, web search with
  sources, a short prompt) gave more than any training: the 27B went from ~80 s to ~15 s a task.
- A model trained on scripted conversations only learns them by heart (12/12 on similar tasks, worse on the
  bench). Conversations solved by a large model, kept only when the world's own check passes, transfer.
- More of the same data, or harder generated worlds, did not move the bench further (`ft5`, `ft6`).
- Pruning a MoE's least-used experts collapses it (keep 50 %: 10/30); compressing every expert harder does not
  (2-bit: 27 to 30/30). On a CPU the MoE writes as fast as the 4B (3B active parameters).
- On a CPU the time goes into writing (11-13 tokens/s), not reading: the prompt cache already works.

## The market, December 2026

New open models that announce strong web-agent scores, measured here the same way (`market.sh`, sidebar
`20abb76`, three runs each; units = `heldout-units*.mjs`):

| Model | File | Bench /30 | Agent /16 | heldout3 /12 (raw) | Units /8 | Units 2 /8 |
|---|---|---|---|---|---|---|
| Qwen3.6 35B-A3B UD-IQ2_M (ships) | 11.5 GB | 26, 29, 27 | 14, 16, 16 | 10, 11, 10 | 6, 5, 7 | 8, 8, 7 |
| Agents-A1 (InternScience, 35B-A3B) i1-IQ2_M | 11.7 GB | 23, 22, 21 | 13, 10, 9 | 10, 10, 8 | 7, 4, 5 | 6, 7, 7 |
| Hivey agent 4B (ft4, ships) | 2.7 GB | 27, 22, 24 | 16, 12, 13 | 9, 10, 9 | 4, 6, 4 | 2, 2, 3 |
| Agents-A1-4B Q4_K_M | 2.7 GB | 22, 20, 21 | 11, 11, 10 | 9, 11, 8 | 5, 6, 7 | 5, 7, 5 |
| LFM2.5-8B-A1B UD-Q4_K_M | 5.3 GB | 17, 15, 18 | 7, 8, 8 | 10, 7, 9 | 3, 4, 2 | 2, 1, 2 |

Announced BrowseComp scores (Agents-A1 75.5, Agents-A1-4B 66.8) do not carry over to this browser's agent.
Agents-A1-4B counts tariff units better than ft4, the one thing ft4 never learned.

## Real sites first (December 2026)

The simulated benches call the agent directly. In the built browser, on real public sandbox sites
(hivey-browser `tests/real_sites.py`, expected values read live), the agent 4B got **0 of 7**: every question
started a web search, the agent acted in a tab of its own, and the page it was given was a former one. Fixed in
the sidebar's code (PR #165): **6 of 7**, with no drop on the benches. No training moved anything as much.

Measured beside it, three runs each (`variant.sh`, `vmeasure.sh`; hard = `hardbench.mjs`, 24 harder tasks):

| Sidebar | 4B bench /30 | 4B agent /16 | 4B hard /24 | MoE bench /30 | MoE agent /16 | MoE hard /24 |
|---|---|---|---|---|---|---|
| main (`20abb76`) | 23, 24, 22 | 11, 12, 11 | 19, 20, 20 | 28, 28, 27 | 15, 15, 15 | 22, 21, 22 |
| this-page fix (shipped) | 22, 27, 25 | 12, 16, 14 | 20, 21, 21 | 28, 28, 29 | 16, 16, 15 | 23, 23, 22 |
| + figures checked in code (`grounding`) | 25, 26, 25 | 13, 16, 14 | 20, 17, 20 | 26, 28, 30 | 13, 15, 16 | 23, 22, 22 |
| + notebook of helpers (`notebook`) | 22, 24, 25 | 13, 13, 14 | 20, 20, 17 | 29, 29, 30 | 15, 16, 16 | 22, 23, 23 |

The figures check and the notebook (`gather`: 20 calls by the 4B) show no gain beyond the noise: not merged.
The 4B misses the same three hard tasks every time: a two-hop question, a table to filter, a cart with a coupon.

Also measured: Gemma 4 26B-A4B UD-IQ2_M (10 GB) bench 27, 29, 28, agent 15, 15, 15, heldout3 8, 8, 10: level with the
shipped MoE on the bench, weaker on the final test. ft4's recipe on Agents-A1-4B (`gpu_chain.sh`): bench 23, 19, 21,
agent 12, 10, 10: no better than its base, rejected.

## Not solved: what each price counts for

Totals where the unit decides (« 7 € par location » counted once, not every day): on the 8 tasks of
`heldout-units.mjs`, the agent 4B gets 2 to 4 right, the MoE 6 or 7, the 27B 7 or 8. Tried, measured, not shipped:

| Attempt | Units (4B) | 30-task bench (4B) |
|---|---|---|
| Training on generated tariffs (`families4.mjs`, `ft7.sh`) | 3, 4, 6 | 23, 25, 22 (from 26, 24, 27) |
| The browser counts from the unit, the model gives quantities (`price_total`, sidebar branch `price-total`) | 4, 4, 5 | — |
| Same, and tariff sums sent there from `calculate` | 3, 3, 3 | 24, 24, 24 |
| Training on the browser's format, exact scripted examples (`ft8.sh`) | 2, 3, 4 | 22, 23, 24 |

`heldout-units2.mjs`, opened once for the last attempt: ft4 4, 6, 4; ft8 4, 6, 7. A point gained on units,
three lost on the bench: not shipped. The counting is right when the quantities are; giving the right
quantities is what these models miss, and each thing taught to the 4B after ft4 (ft5 to ft8) cost it some of
the rest.

Caveat: ft7 trained on about a quarter of its data (`prepare.py` stopped at a trace without tools, a loop the
browser closed; now skipped and counted), so its result says less than it seems.

## Layout

| | |
|---|---|
| `families*.mjs`, `gen.mjs` | generated worlds, scripted experts, the conversations they produce |
| `teacher*.sh`, `self_play.sh`, `hard*.sh` | a model solves generated worlds; passed conversations are kept |
| `prepare.py`, `train.py`, `trial.sh` | the exact prompts the browser sends, LoRA, merge, GGUF, measure |
| `heldout*.mjs`, `frozen.sha256` | the tests; frozen before the work they judge |
| `measure.sh`, `bench30.sh`, `speed.sh` | three runs at once; the sidebar's own bench; one user at a time on a CPU |
| `moe_*.py`, `prune*.sh`, `moe_quants.sh` | the MoE: routing statistics, pruning, quantisations |

`setup.sh` fetches the sidebar, the training tools, llama.cpp's tools and the base model. The scripts run on one
machine with a 24 GB card and expect `llama-server` in `/opt/llm/llama.cpp/build/bin`.

## Licence

Code: MIT. The models are derived from Qwen3.5 4B, Apache 2.0, © Qwen team, Alibaba Cloud.
