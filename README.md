# nu-minions

A nushell implementation of the [MinionS protocol](https://arxiv.org/abs/2502.15964) — Decompose/Execute/Aggregate pipeline for cost-efficient collaboration between local and cloud language models.

No Docker. No Python. Just nushell + Ollama.

---

## How it works

The pipeline has three phases that loop until the remote model decides it has enough information:

```
                ┌─────────────┐
  Document ───▶ │   CHUNK     │ ──▶ [{ id, text }, ...]
                └──────┬──────┘
                       │
                ┌──────▼──────┐
  Query ──────▶ │  DECOMPOSE  │ ◀─── remote model (qwen3.6)
                └──────┬──────┘      breaks query into subtasks
                       │
                ┌──────▼──────┐
                │   EXECUTE   │ ───▶ local model answers each chunk
                └──────┬──────┘      (parallel with par-each)
                       │
                ┌──────▼──────┐
                │  SYNTHESIZE │ ◀─── remote model decides:
                └──────┬──────┘      "provide_final_answer"
                       │              or "request_additional_info"
                       ▼              (loops back to decompose)
```

**Key design:** All LLM calls use Ollama's structured output (`format` schema) so the model returns valid JSON every time. No prompt engineering for JSON formatting, no defensive parsing, no code fences to strip.

Every API call sets `think: false` and `stream: false` for performance.

---

## Requirements

- [nushell](https://www.nushell.sh/) >= 0.111
- [Ollama](https://ollama.com/) running locally
- A model pulled (default: `qwen3.6`)

```bash
ollama pull qwen3.6
```

---

## Quick start

```nushell
use ./src/minions/mod.nu

# Define a spec (both local + remote on same Ollama instance)
let spec = {
  remote: { url: "http://localhost:11434/api/generate", model: "qwen3.6" }
  local:  { url: "http://localhost:11434/api/generate", model: "qwen3.6" }
  chunking: { strategy: "section", size: 3000, overlap: 20 }
  max_rounds: 3
  max_jobs_per_round: 16
  parallel: false
}

# Run the pipeline
open medical_report.txt | mod run $spec "What is the patient's diagnosis?" --verbose
```

Output:
```
Document: 12 chunks
--- Round 1/3 ---
  Decomposing...
  Jobs: 4
  Executing...
  Completed: 4/4 with answers
  Synthesizing...
  Done
```

```nushell
# Result structure
{
  decision: "provide_final_answer",
  answer: "Type 2 diabetes mellitus",
  explanation: "...",
  rounds: 1,
  history: [...]
}
```

---

## Spec format

The spec is a nushell record (or NUON file) with:

```nushell
{
  remote: {                  # Cloud/frontier model
    url: "http://..."        # Ollama /api/generate or /api/chat
    model: "qwen3.6"         # Model name
  }
  local: {                   # On-device model
    url: "http://..."
    model: "qwen3.6"
  }
  chunking: {
    strategy: "section"      # section | paragraph | delimiter | lines
    size: 3000               # chars per chunk (section/delimiter)
    overlap: 20              # char overlap between chunks
  }
  max_rounds: 3              # max DEA loop iterations
  max_jobs_per_round: 16     # cap jobs per round
  parallel: false            # use par-each for local execution
}
```

See `examples/spec.nuon` for a ready-to-use file.

---

## CLI usage

```bash
# Run pipeline
cat document.txt | nu minions.nu run --spec examples/spec.nuon --query "What are the key findings?"

# Test chunking
cat document.txt | nu minions.nu chunk --strategy section --size 500

# Print a schema definition
nu minions.nu schema decompose-output
```

---

## Module structure

```
src/minions/
  mod.nu           # Pipeline orchestrator, public API
  chunk.nu         # Document chunking (section, paragraph, delimiter, lines)
  api.nu           # Ollama API calls with structured output
  schemas.nu       # JSON Schema definitions for format-constrained generation
  prompts.nu       # Prompt templates (no JSON formatting instructions)
  decompose.nu     # Remote model creates jobs from chunks
  execute.nu       # Local model runs jobs (parallel-capable)
  synthesize.nu    # Remote model aggregates results
```

---

## Nushell gotchas

Things that will bite you if you're coming from Python/JS:

**1. Functions returning records need double braces**
```nushell
# BROKEN — nushell sees a block, not a record
export def foo [] {
  type: "object"
  required: ["x"]
}

# FIXED — wrap in extra { }
export def foo [] {
  {
    type: "object"
    required: ["x"]
  }
}
```

**2. `math min` takes list input, not args**
```nushell
# BROKEN
let x = ($a + $b | math min $c)

# FIXED
let x = ([$a, $b, $c] | math min)
```

**3. No `str last-index-of` — reverse the string instead**
```nushell
let last_brace = ($s | str reverse | str index-of "}")
let actual = if $last_brace != -1 { ($s | str length) - 1 - $last_brace } else { -1 }
```

**4. Hyphens in param names become underscores in variables**
```nushell
def foo [--lines-per-chunk: int] {
  # Variable is $lines_per_chunk, NOT $lines-per-chunk
  print $lines_per_chunk
}
```

**5. `use` requires `.nu` extension for absolute paths**
```nushell
# BROKEN
use /tmp/mymodule

# FIXED
use /tmp/mymodule.nu
```

**6. Module can't export a command with same name as the file**
```nushell
# file: execute.nu — BROKEN
export def execute [...] { }

# FIXED — rename the export
export def jobs [...] { }
```

**7. `from json` is lenient — `Result: {"c": 3}` parses as `{Result: {c: 3}}`**
This is why we use Ollama's `format` schema instead of parsing free-text JSON. Structured output means the model can't give us garbage even if it tries.

---

## How structured output works

Instead of asking the model to "return JSON" in the prompt (fragile), we pass a JSON Schema via Ollama's `format` parameter:

```nushell
{
  model: "qwen3.6"
  prompt: "Extract the diagnosis from: ..."
  think: false
  stream: false
  format: {
    type: "object"
    properties: {
      answer: { type: "string" }
      citation: { type: ["string", "null"] }
    }
    required: ["answer", "citation"]
  }
}
```

Ollama constrains the model's token selection at decode time to only produce valid JSON matching the schema. The response is always parseable.

See `src/minions/schemas.nu` for all 5 schemas used by the pipeline.

---

## Compared to the Python repo

| Aspect | Python (HazyResearch) | nu-minions |
|--------|----------------------|------------|
| Dependencies | Docker, Pydantic, fitz, 8 client adapters | nushell, curl (built-in) |
| JSON parsing | Prompt engineering + regex extraction | Ollama `format` schema |
| Parallel execution | asyncio / threading | nushell `par-each` |
| Loop control | Class `__call__` hidden state | Explicit recursive function |
| Lines of code | ~2000 | ~300 |
| Setup | `pip install minions[docker]` | `use ./src/minions/mod.nu` |

---

## License

MIT
