---
name: kaizen-simplify
description: Propose one bounded simplification of the user's tools and workflows.
disable-model-invocation: true
---

# Kaizen simplify

Improve the user's toolset and workflows, not Kaizen's internal implementation. One invocation, one user-facing goal. Leave the repository and live environment unchanged.

1. Resolve `jj root`; interpret repository paths below from there. Inspect the current revision and read `AGENTS.md` and `config.example.toml` in full. Use the requested tool, workflow, or app-config path; otherwise survey active catalogs and application entry points to choose one user workflow, not an exhaustive audit.
2. Reconstruct its effective solution: platforms, feature ownership, selectors, loaders, overrides, shared consumers, and relevant tests. Declared, installed, selected, and used are different states. Consult `.arhive/` for prior solutions; archived content is reference, not active clutter.
3. Prioritize removing or archiving unnecessary tools, consolidating overlapping tools, or replacing custom glue with native capabilities or simpler alternatives. A small behavior-preserving app-config refactor qualifies only when it makes that toolset easier to use, configure, extend, or navigate. Prefer existing mechanisms over another adapter or framework.
4. Support usage claims with relevant, permitted existing usage metadata, citing its source, time range, and blind spots. Missing records or references mean unknown, not unused; rare use alone is not a removal reason. Keep history contents private and add no monitoring or tracking system.
5. Verify the chosen solution against required scenarios and supported platforms. Prefer FOSS alternatives with verified licenses and capabilities, not merely different dependencies. Follow the existing ownership layers: native app configs for behavior, feature catalogs and hooks for software and integration. Preserve requirements; expose any proposed behavior loss explicitly.
6. For an archive proposal, read `docs/feature-format.org` and the ownership safeguards in `.agents/skills/archive/SKILL.md` without executing that workflow. Identify exclusively owned paths, shared references, selector decisions, and retained restoration metadata. Archiving does not uninstall software, remove deployed files, or stop services.

## Finish

Return one compact proposal with:
- **Goal:** name the user's task, the tools involved, and the concrete simplification. A maintainer-only benefit is insufficient.
- **Evidence:** current source paths and lines, usage evidence where relevant, and remaining uncertainty.
- **Scope:** affected files, preserved scenarios, trade-offs, and migration needs.
- **Done:** the smallest validation that proves this goal complete.

Stop after the proposal; implementation needs approval. If essential evidence is missing, ask one decisive question and stop instead. Do not invent a change, append a backlog, or start another improvement.
