---
description: Split and describe recent unnamed Jujutsu revisions using GPT-6 Luna
model: openai-codex/gpt-6-luna
thinking: high
skill: jj
restore: true
---

Follow the loaded `jj` skill and the repository's AGENTS.md.

Inspect the latest five mutable revisions in the current working-copy ancestry, including `@`, unless the arguments specify another count or revision range. Select only non-empty revisions whose descriptions are empty. Capture their change IDs, inspect every selected diff, and process them from oldest to newest.

Split unrelated changes into coherent revisions only where needed. Keep related implementation, tests, and configuration together. Describe every resulting non-empty revision using the repository's conventions. Leave already coherent revisions intact and describe them directly. Use noninteractive commands and `jj --config 'signing.behavior="drop"'` for every Jujutsu invocation.

Preserve the working-copy contents and the combined changes of the selected revisions. Keep existing descriptions and unrelated revisions intact; descendant rebases caused by splitting are expected. Stop if a rewrite introduces conflicts or the requested scope includes immutable revisions. Keep bookmarks unchanged and leave publishing to the user.

Verify the resulting graph and descriptions, and confirm that the working-copy tree matches its initial state. Report the resulting change IDs and descriptions, or say that no matching revisions were found. Respond in the user's language.

Arguments: $@
