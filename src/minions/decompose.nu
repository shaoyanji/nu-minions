# decompose.nu — Remote model decomposes query into jobs
# Output: table of { chunk_id, task, advice, chunk_text }

use prompts.nu *
use api.nu *
use schemas.nu decompose-output

export def initial [spec: record, query: string] {
  let chunks = $in
  let chunks_json = ($chunks | each { |c| { id: $c.id, preview: ($c.text | str substring 0..300) } } | to json -r)
  let prompt = (decompose-prompt $query $chunks_json)
  let result = (call $spec.remote $prompt (decompose-output))

  $result.jobs | each { |job|
    let chunk = ($chunks | where { |c| $c.id == $job.chunk_id } | first)
    { chunk_id: $job.chunk_id, task: $job.task, advice: ($job.advice | default ""), chunk_text: $chunk.text }
  }
}

export def feedback [spec: record, query: string, fb: string] {
  let chunks = $in
  let chunks_json = ($chunks | each { |c| { id: $c.id, preview: ($c.text | str substring 0..300) } } | to json -r)
  let prompt = (decompose-feedback-prompt $query $fb $chunks_json)
  let result = (call $spec.remote $prompt (decompose-output))

  $result.jobs | each { |job|
    let chunk = ($chunks | where { |c| $c.id == $job.chunk_id } | first)
    { chunk_id: $job.chunk_id, task: $job.task, advice: ($job.advice | default ""), chunk_text: $chunk.text }
  }
}
