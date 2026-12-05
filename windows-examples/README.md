# Windows example scripts — llama.cpp on a 10 GB RTX 3080

Production-tested launcher scripts for `llama-server` / `llama-cli`, tuned for a single
**RTX 3080 (10 GB VRAM, sm_86)**, 32 GB RAM and Windows. Every value in these scripts was
measured on that machine — nothing is a guess.

All servers listen on **port 9931** with the OpenAI-compatible API on `/v1` and the model alias
**`llama-home`**, so clients (OpenClaw, the built-in WebUI, any OpenAI SDK) only need:

```
base_url = http://<host>:9931/v1
model    = llama-home
```

---

## 1. Folder layout

```
windows-examples\
├── llserver_Gemma-4-12B.cmd              server  Gemma 4 12B uncensored
├── llstart_*.cmd                         interactive llama-cli twins of the servers
├── llstop.cmd                            stop all llama-server.exe
├── llcheck.cmd                           RAM / VRAM report
├── llhelp.cmd                            dump --help to llama-*.txt
├── lltest.cmd                            API smoke test (one question, prints answer)
```

**Model files are not part of this repository.** The scripts resolve everything relative to
their own location (`set "BASE=%~dp0"`), so they must live **next to** `llama-server.exe` and the
`models\` folder — i.e. in the runtime folder, not in the source tree.

---

## 2. Requirements

| | |
|---|---|
| GPU | NVIDIA RTX 3080, 10 GB VRAM (any Ampere or newer with ≥ 10 GB works) |
| RAM | 32 GB |
| Build | **Unsloth `b12649-mix-c7059d6`** (23 Nov 2026) or newer from [unslothai/llama.cpp](https://github.com/unslothai/llama.cpp/releases) |
| Disk | ~46 GB for the model files below |

> **Inkling 2 Mini: use the Unsloth build.** Earlier mainline versions fail with
> `unknown model architecture: 'inkling2'`. On 23 Nov 2026 Unsloth re-released every quant so

---

## 3. Script catalogue

### Server scripts

(Apache-2.0), dense (cheap KV), vision, 100k context, `q8_0` KV in VRAM, 0.38 GB spare. No drafter:

Run `llama-server.exe` in the **foreground** (Ctrl+C stops it), log to `output\<script>.log`,
print a status line first and a "Done" line after the tool returns. No pre-flight checks: a
missing file surfaces as a tool error, not as a script error.
| Script | Model | ctx | Speculative | Notes |
|---|---|---|---|---|
| `llserver_Gemma-4-12B.cmd` | 12B uncensored `Q4_K_S` | 32768 | MTP, 3 drafts | best quality at short context; 32k is the MTP limit |
| **`llserver_Inkling-2-Mini-IQ1_S-50k.cmd`** | Inkling `IQ1_S` | 50000 | DSpark, 2 drafts | KV in **VRAM** — **33 t/s** at 48k context (3.6× the 100k script) |
| `llstart_Inkling-2-Mini-IQ1_S-50k.cmd` | Inkling `IQ1_S` | 50000 | DSpark |
| **`llserver_Inkling-2-Mini-IQ1_S-75k.cmd`** | Inkling `IQ1_S` | 75000 | DSpark, 2 drafts | KV in **VRAM** — **28 t/s** at 71k context (3.3× the 100k script) |
| `llstart_Inkling-2-Mini-IQ1_S-75k.cmd` | Inkling `IQ1_S` | 75000 | DSpark |
| `llserver_Inkling-2-Mini-IQ1_S-100k.cmd` | Inkling `IQ1_S` | 100000 | DSpark, 2 drafts | KV in **VRAM**, `q4_0` — native kernel; ~365 MiB spare |
| `llstart_Inkling-2-Mini-IQ1_S-100k.cmd` | Inkling `IQ1_S` | 100000 | DSpark |
| `llserver_Qwen3.5-9B-Q4_K_M-128k.cmd` | Qwen3.5-9B `Q4_K_M` | 131072 | none | vision; `q4_0` KV; 0.70 GB spare; **no drafter** |
| `llserver_Qwen3.5-9B-Q3_K_M-128k.cmd` | Qwen3.5-9B `Q3_K_M` | 131072 | none | vision; `q8_0` KV; **0.92 GB spare** — 3-bit quant is what makes `q8_0` fit at 128k |


**KV cache types and FlashAttention:** the installed `ggml-cuda.dll` only ships vector kernels for
`q4_0-q4_0`, `q8_0-q8_0`, `f16-f16` and `bf16-bf16`. Anything else (`q4_1`, `q5_0`, `q5_1`) is converted
to f16 per layer at every token — the log warns "converting K and V to f16 instead (slow)". All Qwen3.5
scripts therefore use `q4_0` (smaller *and* native) except the unsloth 100k one, which uses `q8_0`.
### CLI scripts

`llstart_<model>.cmd` are the interactive twins of the servers: same model and flags, but
`llama-cli.exe` in the foreground with `-lv 3` and a German system prompt (`SYSPROMPT`). They set
no alias and no port — the CLI does not need them.

| Script | Model | ctx | Speculative |
|---|---|---|---|
| `llstart_Gemma-4-12B.cmd` | 12B uncensored `Q4_K_S` | 32768 | MTP |
| `llstart_Qwen3.5-9B-Q4_K_M-128k.cmd` | Qwen3.5-9B `Q4_K_M` | 131072 | none |
| `llstart_Qwen3.5-9B-Q3_K_M-128k.cmd` | Qwen3.5-9B `Q3_K_M` | 131072 | none |

The draft depth is per family — three alternating runs each, quiet desktop:

| Family | `n-max` | Decode | Acceptance |
|---|---|---|---|
| Inkling (DSpark) | 2 | **19.2 t/s** | **58 %** |
| Inkling (DSpark) | 3 | 18.6 t/s | 45.5 % |
| Gemma (MTP) | **3** | **190.5 t/s** | 54.5 % |
| Gemma (MTP) | 2 | 155.3 t/s | 56.5 % |

Gemma gains **23 %** from the third draft, Inkling loses with it — DSpark pays more verification work
per rejected draft. Unsloth's guide recommends 2 for Inkling, which the measurement confirms.

**131072 context with a Q8_0 KV cache** works since the Unsloth build `b12649` (23 Nov 2026). Before
that fix, `q4_0`/`q8_0` caches used *more* VRAM than `f16` (banded attention was missing for those
types). Measured with `IQ2_XXS`, `-ctk/-ctv q8_0`, `--kv-offload`: it loads with 246 MiB left over.

### Helper scripts

| Script | Purpose |
|---|---|
| `llstop.cmd` | Kills `llama-server.exe` by image name (`tasklist`, language independent), checks port 9931, prints GPU memory |
| `llcheck.cmd` | Process RAM plus `nvidia-smi` totals (total / used / free) |
| `llhelp.cmd` | Writes `llama-server.txt` / `llama-cli.txt` help dumps from the binaries next to the script |
| `lltest.cmd` | API smoke test: asks one question against `/v1/chat/completions`, prints answer and speed |

### Common variables

Every script takes two positional arguments (`%~1` KV type, `%~2` context) and an optional third
(`%~3` output path). Everything else is a literal flag in the tool call.

| Variable | Source | Effect |
|---|---|---|
| `KV` | `%~1` | KV cache type for `--cache-type-k/-v` (`q8_0`, `q4_0`) |
| `CTX` | `%~2` | total context (`--ctx-size`) |
| `SYSPROMPT` | fixed (CLI only) | German system prompt via `-sys` |
| `OUTPUT` | `%~3`, default `output\%~n0.log` | log target (`--log-file`), report file for the helpers |

Fixed per-model flags: `-ub` (compute buffer, the strongest lever), `--kv-offload` (KV in VRAM, all
scripts), `-lm none` (no mmap), `--spec-type` (`draft-mtp` Gemma, `draft-dspark` Inkling, `none` Qwen),
`--spec-draft-n-max` (3 Gemma, 2 Inkling), `--reasoning-budget` (256 Gemma/Inkling, 2048 Qwen), `-lv 3`.

## 4. Ports and aliases

One server at a time. `llstop.cmd` before starting another model — 10 GB of VRAM do not fit two.

```
alias   llama-home
port    9931
API     http://<host>:9931/v1   (OpenAI compatible; /health, /props, /slots, /metrics)
WebUI   http://<host>:9931
```

---

## 5. Model files

All files belong in `models\`. Sizes are decimal GB. Every link was verified (HTTP 200).

### Inkling 2 Mini — [unsloth/Inkling-2-Mini-GGUF](https://huggingface.co/unsloth/Inkling-2-Mini-GGUF)

| File | Size | Download |
|---|---|---|
| `Inkling-2-Mini-UD-IQ1_S.gguf` | 7.76 GB | [download](https://huggingface.co/unsloth/Inkling-2-Mini-GGUF/resolve/main/Inkling-2-Mini-UD-IQ1_S.gguf) |
| `mmproj-Inkling-2-Mini-F16.gguf` (vision + audio) | 0.64 GB | [download](https://huggingface.co/unsloth/Inkling-2-Mini-GGUF/resolve/main/mmproj-F16.gguf) |
| `dspark-Inkling-2-Mini-Q8_0.gguf` (drafter) | 0.40 GB | [download](https://huggingface.co/unsloth/Inkling-2-Mini-GGUF/resolve/main/dspark-Inkling-2-Mini-Q8_0.gguf) |

> Use `mmproj-Inkling-2-Mini-F16.gguf`. The repo ships it as `mmproj-F16.gguf` — it was renamed locally
> keep it apart from the Qwen projector). Do **not** use `mmproj-BF16.gguf` — it belongs to a
> different model family.
> different model family.

**`mmproj-F32.gguf`** (1.27 GB) is the same projector at double precision — twice the size for no
measurable quality gain, so `F16` is the default here.
**`imatrix_unsloth.gguf`** (45 MB) is Unsloth's **importance matrix**, not a model: calibration data
that `llama-quantize --imatrix` uses when *creating* a quant. The server and the CLI ignore it, and
colibri refuses it outright. It is only useful if you build your own quant from a larger file.


| File | Size | Used by |
### Qwen3.5-9B — [unsloth/Qwen3.5-9B-GGUF](https://huggingface.co/unsloth/Qwen3.5-9B-GGUF)

| File | Size | Used by |
|---|---|---|
| `Qwen3.5-9B-Q4_K_M.gguf` | 5.68 GB | Q4_K_M 128k (`q4_0` KV) |
| `mmproj-Qwen3.5-F16.gguf` | 0.92 GB | vision for Qwen3.5 (repo ships it as `mmproj-F16.gguf`) |
| `Qwen3.5-9B-Q3_K_M.gguf` | 4.67 GB | Q3_K_M 128k (`q8_0` KV) |

Qwen3.5-9B is **dense** (no `num_experts`) — `--moe-cache-mib` must not be set, or the server aborts with "needs a MoE model".

**No drafter is possible:** the unsloth GGUFs contain **no MTP tensors**. Tested 29 Nov 2026 —
starting with `--spec-type draft-mtp` aborts with *"context type MTP requested but model doesn't
contain MTP layers"*. The code path exists (`common/speculative.cpp` builds the draft context from
the target model's own weights), but the quant has no head. A Qwen drafter needs an MTP quant
(DavidAU publishes them, ~0.2 GB larger).

A drafter would **cost** VRAM, not free it: ~0.1–0.2 GB head weights (measured from the DavidAU file-size
deltas) plus a **second** KV cache for the MTP context, which gets the same `n_ctx` as the target model
(`common/speculative.cpp:2722`) — ~0.28 GB at 128k for that single layer, plus ~0.15 GB compute. Total
~0.4–0.6 GB. More context comes from a smaller KV (`q4_0` saves 1.05 GB at 128k), a smaller quant or a
smaller projector — not from switching the drafter off.
### Gemma 4 12B uncensored — [zaakirio/gemma-4-12b-it-uncensored-GGUF](https://huggingface.co/zaakirio/gemma-4-12b-it-uncensored-GGUF)

| File | Size | Download |
|---|---|---|
| `gemma-4-12b-it-uncensored-Q4_K_S.gguf` | 7.02 GB | [download](https://huggingface.co/zaakirio/gemma-4-12b-it-uncensored-GGUF/resolve/main/gemma-4-12b-it-uncensored-Q4_K_S.gguf) |
| `mmproj-gemma-4-12B-it-bf16.gguf` (vision) | 0.18 GB | [download](https://huggingface.co/zaakirio/gemma-4-12b-it-uncensored-GGUF/resolve/main/mmproj-gemma-4-12B-it-bf16.gguf) |
| `mtp-gemma-4-12b-it-uncensored.gguf` (drafter, matching pair) | 0.47 GB | [download](https://huggingface.co/zaakirio/gemma-4-12b-it-uncensored-GGUF/resolve/main/mtp-gemma-4-12b-it-uncensored.gguf) |

## 6. Measured numbers (RTX 3080, 76k-token prompt)

| Configuration | Prefill | Decode | VRAM free |
|---|---|---|---|
| 12B `Q4_K_S`, 131k, **KV in RAM**, MTP | 1 290 t/s | 21 t/s | 587 MiB |
| **Inkling `IQ1_S`, 75k, KV in VRAM**, DSpark 2, ub 256 | **318 t/s** (70 825 tok in 222 s) | **27,95 t/s** | 473 MiB |
| **Inkling `IQ1_S`, 100k, KV in VRAM, `q5_1` *(historical — no FA kernel, now `q4_0`)***, DSpark 2, ub 256 | **159 t/s** (96 072 tok in 603 s) | **20,90 t/s** | 164 MiB |
| Inkling `IQ1_S`, 75k, KV in VRAM, **`q5_1`** *(historical — no FA kernel)* | 146 t/s | 24,66 t/s | 781 MiB |
| **Inkling `IQ1_S`, 50k, KV in VRAM**, DSpark 2, ub 256 | **323 t/s** (48 010 tok in 148 s) | **33,1 t/s** | 531 MiB |
| Inkling `IQ1_S`, 100k, KV in **RAM**, DSpark 2, ub 256 | **226 t/s** | **27,0 t/s** | 633–731 MiB |
| Inkling `IQ2_XXS`, 100k, KV in **RAM**, DSpark 2, ub 256 | **239 t/s** | **21,2 t/s** | 426 MiB |
| Inkling `IQ2_XXS`, 100k, KV in **VRAM**, DSpark 2 | 34 t/s | 16,6 t/s | 478 MiB |
| Inkling `IQ2_XXS`, 131k, KV in **RAM**, DSpark 2 | **98 t/s** (97 625 tok in 992 s) | 16,8–18,7 t/s | 276–382 MiB |

Reading: a 76k-token agent bootstrap costs ~5 minutes of prefill on Inkling (226–239 t/s on a
realistic prompt) and is the single biggest cost of a cold start. Repetitive filler flashes 98 t/s
and is **not** representative. The 12B cannot hold 131k in VRAM on this card — KV in RAM makes it
~5× slower than the larger models with KV in VRAM.
---

## 7. Known issues

- **`#32771`** (upstream, open): speculative decoding can leave accepted-but-unseen tokens in the
  slot cache when generation stops inside a draft. Rare, but the reason the agent scripts keep
  `THINK_BUDGET` small.
- **FP8 KV cache (`f8_e4m3`) buys nothing on Ampere** — no FP8 tensor cores; `q8_0` has the same
  size and runs through a conversion path anyway.
- **`--spec-draft-p-min > 0` silently disables DSpark** (no confidence head).
- **The chat template bug is fixed here**, not upstream — rerun the patch if you swap the GGUF.
