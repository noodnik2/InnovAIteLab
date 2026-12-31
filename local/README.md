# Local Models & Harnesses

Notes from an investigation on 2026-12-23 into running local LLMs, and the agent harnesses to drive them.

> **Status: research only.** No model has been downloaded or run here yet. Speeds are other people's results
> unless stated otherwise. This area changes quickly, so re-check versions before starting.

## TL;DR

- **Model:** [Qwen4-35B-A3B][qwen4], in Unsloth's `UD-IQ4_XS` version (32 GB download).
- **Expected speed:** above the 20 tokens/second (tok/s) goal. One blogger [measured 37 tok/s][cart] with plain
  llama.cpp on the same GPU.
- **Server:** [llama.cpp][llama], which serves both OpenAI-style and Anthropic-style APIs. Try [Strata][strata]
  later for more speed.
- **Coding harness:** [Pi][pi].
- **General computer, web, and network harness:** [Hermes Agent][hermes].
- **One tool for everything instead:** [Oh My Pi][omp].
- **Claude Code:** can use the local model too, but as a secondary option.
- **Operating systems:** all of these run on Linux, macOS, and Windows. The main exception is Junie Local, whose
  docs list only macOS and Windows.
- **First step:** run the [speed test](#1-test-the-speed). Everything after it depends on the result.

## Test machine

| Part | Measured | Effect |
|---|---|---|
| GPU | NVIDIA RTX 4070, 12 GB | About 9.8 GB free with the desktop and IntelliJ open |
| RAM | 30 GiB, 22 available | Holds the parts of the model that don't fit on the GPU |
| CPU | Intel i7-14700F | Runs those parts |
| Disk | 92 GB free on `/` | Room for the 32 GB model |
| OS | Ubuntu 26.04.1, NVIDIA driver 595 | Ollama, Docker, and Node were not installed |

## Models

**Qwen4-35B-A3B** was released in December 2026 under Apache 2.0. Only about 3B of its 35B parameters are active per
token, so it stays fast even when partly in system RAM.

| Version | GPU + RAM needed | Download | Notes |
|---|---|---|---|
| `UD-IQ3_XXS` | 17.2 GB | 28.7 GB | Fallback if memory or speed is short |
| **`UD-IQ4_XS`** | **20.5 GB** | **32.0 GB** | **Start here** |
| `UD-Q4_K_XL` | 24.7 GB | 36.2 GB | Tight on this machine with IntelliJ open |

Each download includes an 11.5 GB lookup table that can be read from SSD instead of RAM, so use a fast local drive.

**Fallback:** [Gemma 4 12B][gemma], about 8 GB, should fit entirely on the GPU.

### Does the model need to fit entirely on the GPU?

Usually yes, but Qwen4-35B-A3B is an exception because it's a **mixture-of-experts (MoE)** model.

- **Dense models (like Gemma 4 12B):** every token uses all the weights, so any part left in system RAM slows every
  token. Keep these fully on the GPU.
- **MoE models (like Qwen4-35B-A3B):** each token uses only a small share of the weights. The always-used parts stay on
  the GPU, and most of the "expert" weights sit in RAM, where only a few are read per token. The `--n-cpu-moe` flag
  controls this split.

| | Qwen4-35B-A3B, split | Gemma 4 12B, all on GPU |
|---|---|---|
| Writing speed | [37 tok/s reported][cart] | Not looked up; expected to clear 20 |
| Reading long prompts | Slower: [534 tok/s reported][cart] | Expected to be much faster |
| System RAM used | Roughly 12 GB or more | Little |
| Likely quality | Expected to be better | Expected to be lower |

"Expected" entries are judgment, not measurements. No direct quality comparison was found.

The main cost of splitting is prompt reading, which matters because coding agents send long prompts. It also leaves
less RAM for other applications.

**Plan:** start with Qwen4, then run the same coding task on Gemma. Prefer Gemma if it does the job well enough, if
Qwen4 falls below 20 tok/s, or if the PC feels sluggish.

### Speed evidence

| Setup | Speed | Source |
|---|---|---|
| RTX 4070, llama.cpp, `UD-Q4_K_XL` | 37 tok/s | [Blogger's measurement][cart] |
| RTX 4070, Strata, 3- and 4-bit setups | 110–218 tok/s | [Same blogger][cart] |
| Mac M5 Max 128 GB, `UD-Q4_K_XL` | 91 tok/s, or 118 with speculative decoding | [Unsloth][unsloth] (vendor) |

The blogger's PC had a slower CPU (i5-12600K) but more RAM (64 GB) than this one.

## Harnesses

| Harness | Best for | Watch out for |
|---|---|---|
| **[Pi][pi]** | Coding; small, with four default tools and llama.cpp support | No permission system; web access isn't a default tool |
| **[Oh My Pi][omp]** | Everything in one: 31 tools, web search, browser, MCP | [Reportedly][omp-vs-pi] auto-approves everything by default |
| **[Hermes Agent][hermes]** | General assistant: web, scheduled jobs, SSH, MCP | Bigger setup |
| **[Goose][goose]** | Desktop app plus command line, MCP | Little found on its web tools |
| **[OpenCode][opencode]** | Popular open-source alternative to Pi | Not researched closely |
| **[OpenClaw][openclaw]** | Always-on assistant reached through chat apps | Broad access to the machine |
| **Claude Code** | Keeping a familiar tool | Built for Claude models |

- **Why Pi over Oh My Pi:** this assumes fewer tools means shorter prompts and less confusion for a local model.
  No head-to-head test was found. If that's wrong, or one tool matters more, choose Oh My Pi.
- **Why Hermes for web work:** it supports free search through DuckDuckGo or self-hosted SearXNG. Full-page
  extraction needs another provider or its browser tool.

### Safety

- Web pages can contain hidden instructions, and smaller models may be easier to fool.
- In Hermes, set `approvals: mode: manual`, or run it in Docker.
- Run Pi and Oh My Pi in a container, or only in folders you can afford to lose.
- Don't hand over SSH keys for the home network at first.
- Keep the model server on `127.0.0.1`.

## Operating system notes

### At a glance

"nixpkgs" means a package exists in both NixOS 26.11 and unstable.

| Tool | Linux | NixOS | macOS | Windows |
|---|---|---|---|---|
| llama.cpp | Prebuilt CUDA or Vulkan | nixpkgs `llama-cpp` | `brew install llama.cpp`, or the Llama app | `winget install llama.cpp`, or the Llama app |
| Strata | AppImage or script | Not checked | Apple Silicon, M1 or newer | Installer or script |
| Pi | Script | nixpkgs `pi-coding-agent`, or its flake | Script | PowerShell script |
| Oh My Pi | Script | nixpkgs `omp`, or its flake | Homebrew or script | PowerShell script |
| Hermes Agent | Script or app | Own flake and NixOS module | Script or app | PowerShell script, app, or WSL2 |
| Goose | App or CLI | nixpkgs `goose-cli` | App or CLI | App or CLI |
| OpenCode | Homebrew, `.deb`, `.rpm`, AppImage | nixpkgs `opencode`, or its flake | Homebrew | App |
| OpenClaw | Script | nixpkgs `openclaw` | Script | PowerShell script or WSL2 |
| Claude Code | Yes | nixpkgs `claude-code` | Yes | Yes |
| Junie Local | Not in its docs | Not in its docs | M4 or newer, 48 GB+, macOS 26+ | Windows 11, RTX with 12 GB+ |

### Ubuntu

The commands under [Proposed steps](#proposed-steps) are written for this machine.

### NixOS

- **llama.cpp:** the prebuilt Ubuntu files generally won't run as-is on NixOS. Use the package with CUDA turned on:

  ```nix
  {
    nixpkgs.config.allowUnfree = true;  # NVIDIA driver and CUDA
    environment.systemPackages = [
      (pkgs.llama-cpp.override { cudaSupport = true; })
      pkgs.pi-coding-agent
    ];
  }
  ```

- **Version check:** Qwen4 needs a llama.cpp build from about 2026-12-03 or later. NixOS 26.11 had 1.0.0 and unstable
  had 1.1.1; whether either is new enough wasn't checked. An "unknown architecture" error means it's too old.
- **Build time:** the CUDA version may have to compile locally.
- **NVIDIA:** the proprietary driver must also be enabled in the system configuration.

### macOS

- **Memory works differently:** Apple Silicon shares one pool between CPU and GPU, so leave out `--n-cpu-moe`. Total
  memory decides what fits.
- **What fits:** Unsloth recommends `UD-Q4_K_XL` for 32 GB Macs. With 24 GB, try a 3-bit version. With 16 GB, use
  a smaller model.
- **Mac-specific engines:** MLX is Apple's own framework. LM Studio is a friendly desktop app that supports it.
- **Intel Macs:** not a good fit for this.
- **To decide:** the chip and memory of the Mac to be used weren't known when this was written.

### Windows and WSL

- Native Windows works for every tool here, so WSL is optional.
- WSL2 can use the NVIDIA GPU through the Windows driver. Don't install a Linux display driver inside WSL.
- WSL2 gets only half the PC's RAM by default, about 15 GB here. Raise `memory=` in `%UserProfile%\.wslconfig`.
- Keep model files inside the WSL filesystem. Reading from `/mnt/c` is much slower.

## Proposed steps

### 1. Test the speed

This llama.cpp build was checked on this machine: it sees the GPU and has the less common flags below. The full
command hasn't been run with the model.

```bash
mkdir -p ~/opt/llama && cd ~/opt/llama
B=https://github.com/ggml-org/llama.cpp/releases/download/b13683
for f in llama cudart-llama; do
  curl -fL $B/$f-b13683-bin-ubuntu-cuda-12.8-x64.tar.gz | tar xz --strip-components=1
done

LD_LIBRARY_PATH=. ./llama-server \
  -hf unsloth/Qwen4-35B-A3B-GGUF:UD-IQ4_XS --alias qwen4 --no-mmproj \
  --host 127.0.0.1 --port 8080 -c 65536 -np 1 \
  --n-cpu-moe 29 -ctk q8_0 -ctv q8_0 \
  --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU \
  --spec-type draft-mtp --spec-draft-n-max 2 \
  --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.0
```

Open <http://127.0.0.1:8080>, give it a coding task, and read the tok/s in the server log.

| Result | Next move |
|---|---|
| 20 tok/s or more | Continue to step 2; lower `--n-cpu-moe` to use any spare GPU memory |
| Out of GPU memory | Raise `--n-cpu-moe` to 32 or more |
| Under 20 tok/s | Try `UD-IQ3_XXS`, then Gemma 4 12B |

### 2. Try Pi for coding

```bash
curl -fsSL https://pi.dev/install.sh | sh
```

Add the server to `~/.pi/agent/models.json` (untested; compare with [Pi's docs][pi]):

```json
{
  "providers": {
    "local": {
      "baseUrl": "http://127.0.0.1:8080/v1",
      "api": "openai-completions",
      "apiKey": "local",
      "models": [{ "id": "qwen4", "contextWindow": 65536 }]
    }
  }
}
```

**Worth continuing if** it can finish a small, real change in a scratch repo without broken tool calls.

### 3. Try Hermes for web and computer tasks

```bash
curl -fsSL https://hermesagent.com/install.sh | bash
```

Its docs say it detects a llama.cpp server already running on port 8080. Set manual approvals first, then try one web
lookup and one local file search.

### 4. Optionally connect Claude Code

Add this to `~/.bashrc` (or `~/.zshrc` on a Mac). Plain `claude` stays unchanged.

```bash
claude-local() {
  ANTHROPIC_BASE_URL=http://127.0.0.1:8080 ANTHROPIC_AUTH_TOKEN=local \
  ANTHROPIC_MODEL=qwen4 ANTHROPIC_DEFAULT_HAIKU_MODEL=qwen4 \
  CLAUDE_CODE_MAX_CONTEXT_TOKENS=65536 CLAUDE_CODE_SIMPLE_SYSTEM_PROMPT=1 \
  CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 claude "$@"
}
```

- **Slow first reply:** at the blogger's 534 tok/s prompt-reading speed, a 20,000-token prompt takes about 37 seconds.
  Later turns should reuse the cache.
- **Web search:** the built-in tool uses Anthropic's backend, so assume an MCP search server is needed.

### 5. Try Strata for more speed

Only worthwhile once steps 1 and 2 work and speed is the limit. It supports RTX 20–50 series cards on Linux, and its
`strata connect` command shows setup for Pi, Oh My Pi, Hermes, OpenCode, OpenClaw, and Claude Code. Test the same task
on both engines before switching.

## Open questions

- [ ] What speed does this machine actually reach?
- [ ] Is Qwen4 reliable enough at tool calling for daily use?
- [ ] Is Gemma 4 12B, running entirely on the GPU, good enough to be the simpler everyday choice?
- [ ] Does Pi's smaller toolset really beat Oh My Pi with a local model?
- [ ] Which llama.cpp version will the NixOS install have, and does it support Qwen4?
- [ ] Which Mac would be used, and how much memory does it have?

## Sources

- [RTX 4070 measurements][cart]
- [Unsloth's Qwen4 guide][unsloth] and [model files][gguf]
- [Qwen4 on 8, 12, and 16 GB cards][lowvram]
- [Local coding agent comparison][enjoy]
- [Pi vs. Oh My Pi][omp-vs-pi]
- [Claude Code gateway docs][gateway]
- [Junie Local docs][junie]

The macOS engine, WSL, and general NixOS notes come from background knowledge and weren't looked up for this document.

[cart]: https://carteakey.dev/blog/local-inference/running-qwen4-35b-a3b-on-an-rtx-4070/
[enjoy]: https://enjoy.dev/blog/local-coding-agent/
[gateway]: https://code.claude.com/docs/en/llm-gateway-protocol
[gemma]: https://huggingface.co/google/gemma-4-12B-it
[gguf]: https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF
[goose]: https://github.com/aaif-goose/goose
[hermes]: https://github.com/NousResearch/hermes-agent
[junie]: https://junie.jetbrains.com/docs/junie-local.html
[llama]: https://github.com/ggml-org/llama.cpp
[lowvram]: https://www.artificialignorance.net/run-qwen4-35b-a3b-8gb-12gb-16gb-gpu/
[omp]: https://github.com/can1357/oh-my-pi
[omp-vs-pi]: https://www.betterclaw.io/blog/oh-my-pi-vs-pi
[openclaw]: https://github.com/openclaw/openclaw
[opencode]: https://github.com/anomalyco/opencode
[pi]: https://github.com/earendil-works/pi
[qwen4]: https://huggingface.co/Qwen/Qwen4-35B-A3B
[strata]: https://github.com/Niko1221/Strata
[unsloth]: https://unsloth.ai/docs/models/qwen4
