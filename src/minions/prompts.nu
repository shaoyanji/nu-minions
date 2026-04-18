# prompts.nu — Prompt templates for DEA protocol
# No JSON formatting instructions — schema handles output structure

export def worker-prompt [context: string, task: string, advice: string = ""] {
  let advice_block = if ($advice | str length) > 0 {
    $"\n\nAdvice: ($advice)"
  } else { "" }

  $"Document excerpt:
\($context\)

Task: \($task)\($advice_block)

Answer using only the document excerpt. If the information is not present, say so in explanation and leave answer and citation as null."
}

export def decompose-prompt [query: string, chunks_json: string] {
  $"Break this question into subtasks, one per relevant document chunk.

Question: \($query)

Chunks:
\($chunks_json)

For each relevant chunk, create a job with:
- chunk_id: the chunk id to examine
- task: a specific extraction or reasoning task for that chunk
- advice: brief guidance for the worker

Skip chunks that contain no relevant information. Maximum one job per chunk."
}

export def decompose-feedback-prompt [query: string, feedback: string, chunks_json: string] {
  $"Previous round did not find enough information.

Original question: \($query)

What is still missing: \($feedback)

Chunks:
\($chunks_json)

Create new jobs targeting only chunks likely to contain the missing information."
}

export def synthesize-prompt [query: string, outputs_json: string] {
  $"Analyze these worker outputs and decide whether you can answer the question.

Question: \($query)

Worker outputs:
\($outputs_json)

If you have enough information, set decision to provide_final_answer with the answer.
If not, set decision to request_additional_info and explain what is missing."
}
