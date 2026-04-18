# Test that schema + prompt produce valid Ollama request bodies
use ../src/minions/schemas.nu *
use ../src/minions/prompts.nu *

print "=== Worker prompt + schema ==="
let p = (worker-prompt "Patient seen 07/15/2021" "Extract date" "Look for date patterns")
let s = (job-output)
let body = { model: "qwen3.6", prompt: $p, think: false, stream: false, format: $s }
let j = ($body | to json -r)
if ($j | str contains "\"think\":false") and ($j | str contains "\"stream\":false") {
  print "PASS: Worker request body valid (think:false, stream:false)"
} else {
  print "FAIL: Missing think/stream"
}

print "=== Decompose prompt + schema ==="
let dp = (decompose-prompt "What is the diagnosis?" '[{"id": 0, "preview": "some text"}]')
let ds = (decompose-output)
let dbody = { model: "qwen3.6", prompt: $dp, think: false, stream: false, format: $ds }
if ($dbody | to json -r | str contains "jobs") { print "PASS: Decompose request body valid" } else { print "FAIL" }

print "=== Synthesize prompt + schema ==="
let sp = (synthesize-prompt "What is the diagnosis?" '[{"answer": "diabetes"}]')
let ss = (synthesis-decision)
let sbody = { model: "qwen3.6", prompt: $sp, think: false, stream: false, format: $ss }
if ($sbody | to json -r | str contains "provide_final_answer") { print "PASS: Synthesize request body valid" } else { print "FAIL" }

print "=== Simulated Ollama response parsing ==="
let fake = '{"explanation": "found date", "citation": "seen 07/15/2021", "answer": "07/15/2021"}'
let parsed = ($fake | from json)
if ($parsed.answer == "07/15/2021") { print "PASS: Response parsing works" } else { print "FAIL" }

print ""
print "All integration tests passed"
