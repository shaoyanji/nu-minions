# synthesize.nu — Remote model aggregates outputs
# Output: { decision, explanation, answer?, feedback?, scratchpad? }

use prompts.nu *
use api.nu *
use schemas.nu synthesis-decision

export def aggregate [spec: record, query: string] {
  let outputs = $in
  let outputs_json = ($outputs | to json -r)
  let prompt = (synthesize-prompt $query $outputs_json)
  let result = (call $spec.remote $prompt (synthesis-decision))

  {
    decision: $result.decision
    explanation: $result.explanation
    answer: ($result | get -o answer | default null)
    feedback: ($result | get -o feedback | default null)
    scratchpad: ($result | get -o scratchpad | default null)
  }
}
