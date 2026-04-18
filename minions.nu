#!/usr/bin/env nu
# minions.nu — CLI for nu-minions DEA pipeline
#
# Usage:
#   cat doc.txt | nu minions.nu run --spec spec.nuon --query "What is the diagnosis?"
#   nu minions.nu chunk --strategy section --size 500 < doc.txt
#   nu minions.nu schema job-output

def main [] { help main }

# Run the full MinionS pipeline
def "main run" [
  --spec: string = "examples/spec.nuon"
  --query: string
  --doc: string
  --verbose
] {
  let spec_data = (open $spec)
  let document = if ($doc | is-empty) { $in | to text } else { open $doc | to text }
  use src/minions/mod.nu
  $document | mod.nu run $spec_data $query --verbose=$verbose
}

# Chunk a document (for testing)
def "main chunk" [
  --strategy: string = "section"
  --size: int = 3000
  --overlap: int = 20
] {
  use src/minions/chunk.nu
  $in | to text | chunk.nu --strategy $strategy --size $size --overlap $overlap
}

# Print a schema definition (for inspection)
def "main schema" [
  name: string = ""
] {
  use src/minions/schemas.nu
  let schemas = {
    job-output: (schemas job-output)
    job-manifest: (schemas job-manifest)
    decompose-output: (schemas decompose-output)
    synthesis-decision: (schemas synthesis-decision)
  }
  if ($name | is-empty) {
    print "Available schemas: job-output, job-manifest, decompose-output, synthesis-decision"
  } else {
    $schemas | get $name | to json -r
  }
}
