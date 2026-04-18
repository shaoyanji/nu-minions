# mod.nu — MinionS DEA pipeline
#
# Usage:
#   use ./src/minions/mod.nu
#   open doc.txt | mod run $spec "What is the diagnosis?"

use chunk.nu *
use api.nu *
use prompts.nu *
use schemas.nu *
use decompose.nu *
use execute.nu *
use synthesize.nu *

# --- Re-exports ---

export def chunk [
  --strategy: string = "section"
  --size: int = 3000
  --overlap: int = 20
  --delimiter: string = "\n---\n"
  --lines-per-chunk: int = 50
] {
  $in | apply --strategy $strategy --size $size --overlap $overlap --delimiter $delimiter --lines-per-chunk $lines_per_chunk
}
export def schema [name: string] {
  let s = { "job-output": (job-output), "decompose-output": (decompose-output), "synthesis-decision": (synthesis-decision), "job-manifest": (job-manifest) }
  $s | get $name
}

# --- Pipeline loop ---

def run-round [
  chunks: table
  spec: record
  query: string
  round: int
  max_rounds: int
  max_jobs: int
  use_parallel: bool
  feedback: string
  history: list
  verbose: bool
] {
  if $round > $max_rounds {
    return { decision: "max_rounds_reached", answer: null, explanation: "Max rounds exhausted", rounds: ($round - 1), history: $history }
  }
  if $verbose { print $"--- Round ($round)/($max_rounds) ---" }

  let j = if $feedback == "" {
    if $verbose { print "Decomposing..." }
    $chunks | initial $spec $query
  } else {
    if $verbose { print "Decomposing (feedback)..." }
    $chunks | feedback $spec $query $feedback
  }

  let job_count = ($j | length)
  let take = ([$job_count, $max_jobs] | math min)
  let capped = ($j | first $take)
  if $verbose { print $"  Jobs: ($take)" }

  if $verbose { print "Executing..." }
  let out = if $use_parallel {
    $capped | jobs $spec --parallel
  } else {
    $capped | jobs $spec
  }
  if $verbose {
    let n = ($out | where { |o| $o.answer != null } | length)
    print $"  Completed: ($n)/($take) with answers"
  }

  if $verbose { print "Synthesizing..." }
  let dec = ($out | aggregate $spec $query)

  let entry = { round: $round, jobs: $take, decision: $dec.decision, explanation: $dec.explanation }
  let hist = ($history | append $entry)

  if $dec.decision == "provide_final_answer" {
    if $verbose { print "Done" }
    return { decision: "provide_final_answer", answer: $dec.answer, explanation: $dec.explanation, rounds: $round, history: $hist }
  }

  let fb = ($dec | get -o feedback | default "")
  if $verbose { print $"  Need more: ($fb)" }

  run-round $chunks $spec $query ($round + 1) $max_rounds $max_jobs $use_parallel $fb $hist $verbose
}

# --- Public API ---

export def run [
  spec: record
  query: string
  --verbose
] {
  let doc = $in
  let cs = ($spec | get -o chunking | default { strategy: "section", size: 3000, overlap: 20 })

  let chunks = ($doc | apply
    --strategy ($cs | get -o strategy | default "section")
    --size ($cs | get -o size | default 3000)
    --overlap ($cs | get -o overlap | default 20)
  )

  let mr = ($spec | get -o max_rounds | default 5)
  let mj = ($spec | get -o max_jobs_per_round | default 16)
  let par = ($spec | get -o parallel | default false)

  if $verbose { print $"Document: ($chunks | length) chunks" }

  run-round $chunks $spec $query 1 $mr $mj $par "" [] $verbose
}
