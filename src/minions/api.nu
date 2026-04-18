# api.nu — Ollama API with structured output
# All calls use think:false, stream:false, format:<schema>

# Call Ollama /api/generate with structured output schema
# Returns parsed record directly — no JSON cleanup needed
export def generate [
  url: string
  model: string
  prompt: string
  schema: record
] {
  let body = {
    model: $model
    prompt: $prompt
    think: false
    stream: false
    format: $schema
  }

  let resp = (http post $url ($body | to json -r) | from json)
  $resp | get response | from json
}

# Call Ollama /api/chat with structured output schema
export def chat [
  url: string
  model: string
  messages: list
  schema: record
] {
  let body = {
    model: $model
    messages: $messages
    think: false
    stream: false
    format: $schema
  }

  let resp = (http post $url ($body | to json -r) | from json)
  $resp | get message.content | from json
}

# Auto-dispatch: detect generate vs chat endpoint
export def call [
  config: record
  prompt: string
  schema: record
] {
  let url = ($config | get -o url | default "http://localhost:11434/api/generate")
  let model = ($config | get -o model | default "qwen3.6")

  if ($url | str contains "/api/chat") {
    chat $url $model [{ role: "user", content: $prompt }] $schema
  } else {
    generate $url $model $prompt $schema
  }
}
