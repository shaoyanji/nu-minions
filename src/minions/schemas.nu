# schemas.nu — JSON Schema definitions for Ollama structured output
# Each function returns a record that Ollama uses for format-constrained generation
#
# Nushell quirk: `export def foo [] { key: val }` is ambiguous (record vs block).
# Always wrap the return value in an extra `{ }` block.

export def job-output [] {
  {
    type: "object"
    properties: {
      explanation: { type: "string" }
      citation: { type: ["string", "null"] }
      answer: { type: ["string", "null"] }
    }
    required: ["explanation", "citation", "answer"]
  }
}

export def job-manifest [] {
  {
    type: "object"
    properties: {
      chunk_id: { type: "integer" }
      task: { type: "string" }
      advice: { type: "string" }
    }
    required: ["chunk_id", "task", "advice"]
  }
}

export def decompose-output [] {
  {
    type: "object"
    properties: {
      jobs: {
        type: "array"
        items: {
          type: "object"
          properties: {
            chunk_id: { type: "integer" }
            task: { type: "string" }
            advice: { type: "string" }
          }
          required: ["chunk_id", "task", "advice"]
        }
      }
    }
    required: ["jobs"]
  }
}

export def synthesis-decision [] {
  {
    type: "object"
    properties: {
      decision: { type: "string", enum: ["provide_final_answer", "request_additional_info"] }
      explanation: { type: "string" }
      answer: { type: ["string", "null"] }
      feedback: { type: ["string", "null"] }
      scratchpad: { type: ["string", "null"] }
    }
    required: ["decision", "explanation"]
  }
}

export def pipeline-result [] {
  {
    type: "object"
    properties: {
      decision: { type: "string" }
      answer: { type: ["string", "null"] }
      explanation: { type: "string" }
      rounds: { type: "integer" }
    }
    required: ["decision", "answer", "explanation", "rounds"]
  }
}
