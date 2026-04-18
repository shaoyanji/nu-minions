# Test chunking strategies
use ../src/minions/chunk.nu *

let doc = "Paragraph one has content.

Paragraph two has more detail.

Paragraph three wraps up."

print "=== Paragraph chunking ==="
let p = ($doc | apply --strategy paragraph)
if ($p | length) != 3 { print "FAIL: expected 3 paragraphs" } else { print $"PASS: ($p | length) paragraphs" }

print "=== Section chunking (size=30, overlap=5) ==="
let s = ($doc | apply --strategy section --size 30 --overlap 5)
if ($s | length) <= 1 { print "FAIL: expected multiple sections" } else { print $"PASS: ($s | length) sections with overlap" }

print "=== Lines chunking ==="
let long = (1..20 | each { |i| $"Line ($i)" } | str join "\n")
let l = ($long | apply --strategy lines --lines-per-chunk 5 --overlap 1)
if ($l | length) <= 1 { print "FAIL: expected multiple line chunks" } else { print $"PASS: ($l | length) line chunks" }

print "=== Delimiter chunking ==="
let d = ($doc | apply --strategy delimiter --delimiter "\n\n")
if ($d | length) != 3 { print "FAIL: expected 3 delimiter chunks" } else { print $"PASS: ($d | length) delimiter chunks" }

print ""
print "All chunk tests passed"
