# chunk.nu — Document chunking strategies
# Input: string (the document)
# Output: table of { id: int, text: str }

# Chunk by fixed-size sections with optional overlap
export def by-section [
  size: int = 3000
  overlap: int = 20
] {
  let doc = $in
  let len = ($doc | str length)
  mut chunks = []
  mut start = 0
  mut id = 0

  while $start < $len {
    let end_raw = ($start + $size - 1)
    let end = ([$end_raw, ($len - 1)] | math min)
    let text = ($doc | str substring $start..$end)
    $chunks = ($chunks | append { id: $id, text: $text })
    $start = ($start + $size - $overlap)
    $id = ($id + 1)
  }

  $chunks
}

# Chunk by splitting on double-newline (paragraphs)
export def by-paragraph [] {
  let doc = $in
  $doc
  | split row "\n\n"
  | enumerate
  | each { |it| { id: $it.index, text: ($it.item | str trim) } }
  | where { |it| ($it.text | str length) > 0 }
}

# Chunk by a named delimiter, sub-chunking oversized pieces
export def by-delimiter [
  delimiter: string = "\n---\n"
  max_size: int = 8000
] {
  let doc = $in
  let raw = ($doc | split row $delimiter | enumerate)

  mut chunks = []
  mut id = 0
  for entry in $raw {
    let text = ($entry.item | str trim)
    if ($text | str length) == 0 { continue }
    if ($text | str length) > $max_size {
      let sub = ($text | by-section $max_size 0)
      for s in $sub {
        $chunks = ($chunks | append { id: $id, text: $s.text })
        $id = ($id + 1)
      }
    } else {
      $chunks = ($chunks | append { id: $id, text: $text })
      $id = ($id + 1)
    }
  }

  $chunks
}

# Chunk by line count
export def by-lines [
  lines_per_chunk: int = 50
  overlap: int = 2
] {
  let doc = $in
  let all_lines = ($doc | lines)
  let total = ($all_lines | length)
  mut chunks = []
  mut start = 0
  mut id = 0

  while $start < $total {
    let end = ([($start + $lines_per_chunk), $total] | math min)
    let count = $end - $start
    let text = ($all_lines | skip $start | first $count | str join "\n")
    $chunks = ($chunks | append { id: $id, text: $text })
    $start = ($start + $lines_per_chunk - $overlap)
    $id = ($id + 1)
  }

  $chunks
}

# Dispatch to strategy
export def apply [
  --strategy: string = "section"
  --size: int = 3000
  --overlap: int = 20
  --delimiter: string = "\n---\n"
  --lines-per-chunk: int = 50
] {
  let doc = $in
  match $strategy {
    "section"   => { $doc | by-section $size $overlap }
    "paragraph" => { $doc | by-paragraph }
    "delimiter" => { $doc | by-delimiter $delimiter $size }
    "lines"     => { $doc | by-lines $lines_per_chunk $overlap }
    _           => { error make { msg: $"unknown chunking strategy: ($strategy)" } }
  }
}
