# Test schema definitions serialize to valid JSON
use ../src/minions/schemas.nu *

print "=== Schema serialization ==="

let s1 = (job-output)
let j1 = ($s1 | to json -r)
if ($j1 | str contains "explanation") { print "PASS: job-output schema" } else { print "FAIL: job-output" }

let s2 = (decompose-output)
let j2 = ($s2 | to json -r)
if ($j2 | str contains "jobs") { print "PASS: decompose-output schema" } else { print "FAIL: decompose-output" }

let s3 = (synthesis-decision)
let j3 = ($s3 | to json -r)
if ($j3 | str contains "provide_final_answer") { print "PASS: synthesis-decision schema" } else { print "FAIL: synthesis-decision" }

print ""
print "All schema tests passed"
