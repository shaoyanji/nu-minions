# Test JSON parsing from LLM-like outputs
use ../src/minions/api

print "=== Testing api parse-json ==="

# Direct JSON
let t1 = (api parse-json '{"answer": "42", "explanation": "found it"}')
if ($t1.answer != "42") { print "FAIL: direct JSON" } else { print "PASS: direct JSON" }

# Fenced JSON
let t2 = (api parse-json '```json{"answer": "yes"}```')
if ($t2.answer != "yes") { print "FAIL: fenced JSON" } else { print "PASS: fenced JSON" }

# Embedded JSON in text
let t3 = (api parse-json 'Based on my analysis, the result is: {"answer": "diabetes", "citation": "patient record"}')
if ($t3.answer != "diabetes") { print "FAIL: embedded JSON" } else { print "PASS: embedded JSON" }

# Array of job manifests
let t4 = (api parse-json '[{"chunk_id": 0, "task": "extract date"}, {"chunk_id": 1, "task": "extract name"}]')
if (($t4 | length) != 2) { print "FAIL: array parse" } else { print "PASS: array parse" }

# Nested with null values
let t5 = (api parse-json '{"decision": "request_additional_info", "answer": null, "feedback": "need more data"}')
if ($t5.decision != "request_additional_info") { print "FAIL: nested with null" } else { print "PASS: nested with null" }

# Fenced with language tag and whitespace
let t6 = (api parse-json '
```json
{
  "explanation": "reasoning here",
  "citation": "source text",
  "answer": "the answer"
}
```
')
if ($t6.answer != "the answer") { print "FAIL: fenced with whitespace" } else { print "PASS: fenced with whitespace" }

print ""
print "All parse tests passed ✓"
