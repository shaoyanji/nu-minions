# execute.nu — Local model executes jobs
# Output: table of { chunk_id, task, explanation, citation, answer }

use prompts.nu *
use api.nu *
use schemas.nu job-output

def run-job [spec: record] {
  let job = $in
  let prompt = (worker-prompt $job.chunk_text $job.task $job.advice)

  let result = (try {
    call $spec.local $prompt (job-output)
  } catch {
    { explanation: "API call failed", citation: null, answer: null }
  })

  {
    chunk_id: $job.chunk_id
    task: $job.task
    explanation: $result.explanation
    citation: $result.citation
    answer: $result.answer
  }
}

export def jobs [spec: record, --parallel] {
  let jobs = $in
  if $parallel {
    $jobs | par-each { |j| $j | run-job $spec }
  } else {
    $jobs | each { |j| $j | run-job $spec }
  }
}
