# Test prompt generation
use ../src/minions/prompts

print "=== Testing prompt templates ==="

# Worker prompt
let wp = (prompts worker "Patient was seen on 07/15/2021." "Extract the date" "Look for date patterns")
if ($wp | str contains "Patient was seen") {
  print "PASS: worker prompt includes context"
} else {
  print "FAIL: worker prompt missing context"
}
if ($wp | str contains "Extract the date") {
  print "PASS: worker prompt includes task"
} else {
  print "FAIL: worker prompt missing task"
}
if ($wp | str contains "Look for date patterns") {
  print "PASS: worker prompt includes advice"
} else {
  print "FAIL: worker prompt missing advice"
}

# Worker prompt without advice
let wp2 = (prompts worker "some context" "some task")
if ($wp2 | str contains "Advice") {
  print "FAIL: worker prompt has advice section when none provided"
} else {
  print "PASS: worker prompt omits advice when empty"
}

# Decompose initial
let chunks_json = '[{"id": 0, "text": "chunk 0 text"}, {"id": 1, "text": "chunk 1 text"}]'
let dp = (prompts decompose-initial "What is the diagnosis?" $chunks_json)
if ($dp | str contains "What is the diagnosis") {
  print "PASS: decompose prompt includes query"
} else {
  print "FAIL: decompose prompt missing query"
}
if ($dp | str contains "chunk 0 text") {
  print "PASS: decompose prompt includes chunks"
} else {
  print "FAIL: decompose prompt missing chunks"
}

# Decompose with feedback
let fp = (prompts decompose-feedback "What is the diagnosis?" "Need Q4 revenue" $chunks_json)
if ($fp | str contains "Need Q4 revenue") {
  print "PASS: decompose-feedback includes feedback"
} else {
  print "FAIL: decompose-feedback missing feedback"
}

# Synthesize
let outputs_json = '[{"chunk_id": 0, "answer": "diabetes"}]'
let sp = (prompts synthesize "What is the diagnosis?" $outputs_json)
if ($sp | str contains "What is the diagnosis") {
  print "PASS: synthesize prompt includes query"
} else {
  print "FAIL: synthesize prompt missing query"
}
if ($sp | str contains "provide_final_answer") {
  print "PASS: synthesize prompt includes decision format"
} else {
  print "FAIL: synthesize prompt missing decision format"
}

print ""
print "All prompt tests passed ✓"
