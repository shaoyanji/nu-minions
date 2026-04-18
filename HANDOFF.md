# Handoff — nu-minions v0.1

## Status

Pipeline is **syntactically complete and unit-tested**. All pure-logic tests pass (chunking, schemas, prompt generation, simulated response parsing). Needs end-to-end testing against a live Ollama instance with `qwen3.6`.

## What works

- ✅ Module loads: `use ./src/minions/mod.nu`
- ✅ Chunking: section, paragraph, delimiter, lines
- ✅ Schema generation: all 5 schemas serialize to valid JSON
- ✅ Prompt templates: clean, no JSON formatting instructions
- ✅ API layer: Ollama `/api/generate` with `think:false`, `stream:false`, `format:<schema>`
- ✅ DEA loop: recursive function, explicit round control
- ✅ CLI: `minions.nu run`, `minions.nu chunk`, `minions.nu schema`
- ✅ All 3 test suites pass (9 tests total)

## What needs testing

1. **Live Ollama call** — `open some_doc.txt | mod run $spec "question" --verbose`
2. **Schema compliance** — does `qwen3.6` actually return valid structured output matching our schemas? If fields are wrong, adjust schemas in `src/minions/schemas.nu`
3. **Multi-round loop** — does the feedback→decompose→execute→synthesize cycle converge?
4. **`par-each` parallelism** — does `--parallel` flag work with multiple local jobs?

## Known nushell gotchas (documented in README §Nushell gotchas)

1. Functions returning records need double braces: `def foo [] { { key: val } }`
2. `math min` takes list input: `[a, b] | math min` not `math min $b`
3. No `str last-index-of` — reverse string + `str index-of`
4. Hyphens in param names → underscores in vars: `--lines-per-chunk` → `$lines_per_chunk`
5. `use` requires `.nu` extension for absolute paths
6. Module can't export command with same name as file
7. `from json` is lenient — this is why we use `format` schema instead

## File tree

```
nu-minions/
├── minions.nu              # CLI entry point
├── README.md               # Full documentation
├── HANDOFF.md              # This file
├── examples/
│   └── spec.nuon           # Example protocol spec
├── src/minions/
│   ├── mod.nu              # Pipeline orchestrator (public API: run, chunk, schema)
│   ├── chunk.nu            # Document chunking (4 strategies)
│   ├── api.nu              # Ollama API calls (generate, chat, call)
│   ├── schemas.nu          # JSON Schema definitions (5 schemas)
│   ├── prompts.nu          # Prompt templates (4 prompts)
│   ├── decompose.nu        # Remote model → jobs
│   ├── execute.nu          # Local model → answers
│   └── synthesize.nu       # Remote model → decision
└── tests/
    ├── test_chunk.nu       # Chunking strategy tests
    ├── test_schemas.nu     # Schema serialization tests
    └── test_integration.nu # Prompt + schema + simulated response tests
```

## To test end-to-end

```bash
# Make sure Ollama is running with qwen3.6 pulled
ollama pull qwen3.6

# Then from the project directory:
cd /var/lib/hermes/workspace/share/projects/nu-minions

# Quick smoke test
nix run nixpkgs#nushell -- -c '
  use ./src/minions/mod.nu
  let spec = {
    remote: { url: "http://localhost:11434/api/generate", model: "qwen3.6" }
    local:  { url: "http://localhost:11434/api/generate", model: "qwen3.6" }
    chunking: { strategy: "section", size: 2000, overlap: 20 }
    max_rounds: 2
    max_jobs_per_round: 4
    parallel: false
  }
  open /path/to/some/document.txt | mod run $spec "What is this document about?" --verbose
'
```

## If structured output fails

Ollama's `format` constrains the model at decode time. If `qwen3.6` returns errors:

1. Check the schema isn't too complex — try simplifying to flat objects
2. Some models handle `enum` poorly — remove `enum` from `synthesis-decision` schema and validate in code instead
3. The `type: ["string", "null"]` union syntax may not work on older Ollama — try `type: "string"` and handle nulls in code
4. Check Ollama version: structured output requires Ollama >= 0.1.34

## Git repo

This project is at `/var/lib/hermes/workspace/share/projects/nu-minions`. Not yet pushed to a remote — needs a git init + push to GitHub if desired.
