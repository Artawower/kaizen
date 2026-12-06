# Provider and orchestration extension effectiveness

## What is maintained as of 2026-12-06?

### Takeaway

Several provider adapters are stale relative to built-in Pi capabilities, while Antigravity, Pi Link and Pi Free remain active. A publication date demonstrates maintenance, not improved task completion.

### Cited Findings

| Package | Latest verified publication | Installed version from parent audit | Evidence |
|---|---|---|---|
| `@estebanforge/pi-antigravity-bridge` | `1.20.1`; npm snapshot says published 21 hours before the current crawl; exact calendar date not independently verified | 1.20.1 | [npm](https://www.npmjs.com/package/%40estebanforge/pi-antigravity-bridge?activeTab=readme) |
| `@tian.zuo/pi-antigravity` | 0.12.1, 2026-11-02 | 0.11.4 | [Pi package entry](https://pi.dev/packages/@tian.zuo/pi-antigravity) |
| `@thesethrose/pi-zai-provider` | 1.0.0; npm cached results give inconsistent relative ages, so exact date unresolved | 1.0.0 | [npm](https://www.npmjs.com/package/%40thesethrose/pi-zai-provider?activeTab=versions), [repository](https://github.com/TheSethRose/pi-zai-provider) |
| `pi-alibaba-models` | 1.1.1, 2026-09-06 | 1.1.1 | [Pi package entry](https://pi.dev/packages/pi-alibaba-models) |
| `@benvargas/pi-claude-code-use` | 3.0.1, 2026-10-25 | 3.0.1 | [release](https://github.com/ben-vargas/pi-packages/releases) |
| `pi-opencode-bridge` | 0.2.1, 2026-06-01 | 0.2.1 | [Pi package entry](https://pi.dev/packages/pi-opencode-bridge) |
| `pi-free` | 2.9.0, 2026-11-15 | 2.8.4 in separate PiG configuration | [Pi package entry](https://pi.dev/packages/pi-free) |
| `pi-open-agents` | 0.1.34, 2026-11-15 | 0.1.34 globally; Servitors bundles an older version | [Pi package entry](https://pi.dev/packages/pi-open-agents) |
| `@andrewjacop/pi-herdr` | 0.6.0, 2026-09-27 | 0.6.0 | [Pi package entry](https://pi.dev/packages/@andrewjacop/pi-herdr) |
| `pi-link` | 0.7.0, 2026-11-17 | 0.5.x in local installations | [Pi package entry](https://pi.dev/packages/pi-link) |
| `pi-jj-auto` | 0.1.6, 2026-05-05 | 0.1.6 | [Pi package entry](https://pi.dev/packages/pi-jj-auto) |
| `pi-secret-guard` | Pi package entry lists 1.2.15, 2026-03-28; another aggregator labels it updated 2026-11-28, which is not proof of a new release | 1.2.15 | [Pi package entry](https://pi.dev/packages/pi-secret-guard), [conflicting aggregator](https://www.termo.ai/packages/pi-secret-guard) |

- The ZAI repository displays only one commit and a fixed model catalog, but its exact last commit date was not available through the browser. This is a thin adapter, not evidence of a maintained dynamic catalog. [Repository](https://github.com/TheSethRose/pi-zai-provider).
- Servitors public source could not be fetched. Local `package.json` declares version 0.5.1, bundled `pi-link` 0.5.0 and `pi-open-agents` 0.1.22. This is local evidence only; do not describe it as a publicly validated release history. [Local manifest](/Users/darkawower/.pi/agent/git/github.com/Artawower/pi-servitors/package.json).

### Inferences

- Pi Link and Pi Free are behind their latest published versions. Do not update bundled dependencies inside Servitors independently: the bundle may rely on its pinned API contracts.
- Old versions of small workflow guards are not automatically ineffective. Conversely, a provider catalog may become obsolete even when its JavaScript still loads.

### Gaps

- Exact newest commit dates are not verified for every repository. Publication dates above must not be relabeled as last code-update dates.
- Neither download counts nor stars establish better coding outcomes, so they are deliberately excluded from the recommendations.

## What do user reports and reproducible failures show?

### Takeaway

The strongest practical evidence is narrowly scoped: Antigravity polling wasted quota until fixed; Claude OAuth adapters have live request-level validation; Alibaba and Herdr have unresolved, specific user-reported failures. There are no independent comparative task-success benchmarks for this collection.

### Cited Findings

- **EstebanForge Antigravity:** on 2026-11-25 user `pkulak` reported that immediate `STILL RUNNING` polling repeatedly consumed LLM turns, quota and context during a long command. The maintainer shipped long polling in 1.16.0 on 2026-11-26, and the reporter thanked them. This is a concrete efficiency defect, a dated fix, and some independent confirmation; installed 1.20.1 is newer than that fix. [Issue 29](https://github.com/EstebanForge/pi-extensions/issues/29).
- An independent Windows user opened a console-flashing report on 2026-12-04. It concerns GUI-hosted Windows subprocesses and is not evidence of a macOS crash. [Issue 42](https://github.com/EstebanForge/pi-extensions/issues/42).
- Bridge documentation says the `agy` driver maintains a separate conversation, sends only the latest ordinary user turn, and performs its own native writes. Zero displayed cost is not a measurement of compute/token efficiency. The package supplies a real provider integration but cannot make a blanket promise of faster or higher-quality coding. [Package documentation](https://pi.dev/packages/%40estebanforge/pi-antigravity-bridge?name=pi+extension).
- **Claude Code Use:** release 3.0.1 on 2026-10-25 restored tool aliasing after live requests showed real flat Exa tool names being routed to extra usage. Maintainer tests report default requests and aliased tool execution succeeding, while the same request with aliases disabled returned HTTP 400. This is stronger than a generic README claim, but is maintainer-run request-level evidence rather than an independent productivity benchmark. [Release notes](https://github.com/ben-vargas/pi-packages/releases).
- One Discord participant on 2026-08-27 said they had used Claude Code Use for months without a problem; another warned about subscription-policy risk. These are anecdotes, not a reliability rate or a current guarantee. [Archived discussion](https://www.answeroverflow.com/m/1542442988855099392).
- **Alibaba:** the open issue list includes Kimi K3 unsupported `thinking_budget` and Singapore endpoint role/parameter failures, filed 2026-08-30 and 2026-08-25. A later report filed 2026-10-20 demonstrates DeepSeek V4.1 accepting an image directly while the extension marks it text-only, causing Pi to drop image attachments. These are model/endpoint-specific limits, not proof the whole adapter is useless. [Open issues](https://github.com/Fornace/pi-alibaba-models/issues), [vision reproduction](https://github.com/Fornace/pi-alibaba-models/issues/13).
- **Pi Herdr:** user `tharanee-bit` reported on 2026-10-06 that version 0.6.0 leaves completed autonomous child panes open when sibling messages falsely count as human takeover. The report is still open in the fetched source and includes a reproduction. [Issue 19](https://github.com/AndrewJacop/pi-herdr/issues/19).
- **Pi Open Agents:** an open user feature request from 2026-10-01 concerns primary-agent filtering of extension tools. Its existence narrows the supported behavior; the project has test infrastructure, but its contribution guide says integration tests use in-memory fakes rather than real Pi processes. [Issues](https://github.com/andrea-tomassi/pi-open-agents/issues), [testing policy](https://github.com/andrea-tomassi/pi-open-agents/blob/main/CONTRIBUTING.md).
- **Pi Free:** user `tbrandenburg` reproduced missing public catalogs in 12 of 14 dynamic-fetch providers on 2026-08-09; the maintainer fixed eligible anonymous catalogs on 2026-08-14. The issue is closed and predates installed 2.8.4, so it is evidence of support and historical brittleness, not a current reason to disable that version. [Issue 421](https://github.com/apmantza/pi-free/issues/421).
- Pi Free's own source documents network-degraded startup fetching measured as high as about 66 seconds across keyed providers before an 8-second startup deadline was introduced. This is source documentation of an implementation measurement, not an independent benchmark. [Constants and provider policy](https://github.com/apmantza/pi-free/blob/master/constants.ts).
- **Secret Guard:** a third-party catalog explicitly shows zero published reviews; its observed sandbox run only confirms registration on `tool_call`. It does not establish secret-detection recall or false-positive rate. [Third-party listing](https://piext.tech/packages/pi-secret-guard/).

### Inferences

- Keeping a single actively maintained Antigravity implementation is defensible; replacing Tian with EstebanForge is a unification decision, not a proven quality win from comparative trials.
- Claude Code Use has a specific demonstrated purpose for Anthropic OAuth. It contributes no measured value for other providers and should be an optional subscription adapter, not core infrastructure.
- Alibaba's static heuristics need explicit per-model smoke checks before trusting multimodal/reasoning behavior. Recent open issues reduce confidence in blanket compatibility claims.
- Servitors, Pi Link, Open Agents and Pi Herdr should be assessed as orchestration mechanisms with different roles. No public evidence here establishes that loading all of them yields better outcomes than a simpler pipeline.

### Gaps

- No reliable independent reviews were found for Servitors, Pi JJ Auto, the Tian adapter, OpenCode Bridge or ZAI Provider beyond package/author descriptions.
- No defensible percentage improvement in coding quality, token savings, or wall-clock task completion can be assigned to these adapters from the available sources.
- Public issue snapshots can lag. Treat an issue as open at retrieval, not guaranteed unchanged forever.

## Which extensions justify their complexity?

### Takeaway

Two adapters have a strong redundancy case: ZAI Provider and OpenCode Bridge. Orchestration and provider bridges should be selected for a needed capability, with confidence grounded in their failure boundaries rather than package activity alone.

### Cited Findings

- Pi's built-in `zai` uses the exact coding endpoint `https://api.z.ai/api/coding/paas/v4`; upstream clarified its display name on 2026-06-22 while keeping provider ID and key unchanged. The SethRose extension registers that same provider ID and endpoint with its own fixed catalog. **Recommendation: disable the extension for ordinary ZAI Coding Plan use; confidence high.** [Upstream confirmation](https://github.com/earendil-works/pi/issues/5965), [extension source](https://github.com/TheSethRose/pi-zai-provider/blob/main/index.ts).
- Pi already supports OpenCode Zen and Go. OpenCode Bridge adds discovery from local OpenCode registry files and shared auth under `oc-sdk-zen`/`oc-sdk-go`, not a fundamentally different transport. **Recommendation: disable by default unless that registry/auth-sharing behavior is specifically required; confidence high for overlap, medium for safe migration of any sessions naming the adapter's IDs.** [Pi provider CLI source](https://github.com/earendil-works/pi/blob/main/packages/coding-agent/src/cli/args.ts), [bridge documentation](https://pi.dev/packages/pi-opencode-bridge).
- Secret Guard checks Git commit/push command forms, rather than providing a general filesystem secret barrier or a JJ hook. **Recommendation: disable in JJ-only work; retain optionally for Git workflows. This is capability mismatch, not evidence the scanner is inaccurate.** [Scanner source](https://github.com/acarerdinc/pi-secret-guard/blob/master/extensions/scanner.ts).
- Pi JJ Auto provides a small deterministic revision guard and auto-description mechanism. **Recommendation: optional useful guard for JJ, with no claim of independently demonstrated net productivity benefit.** [Package behavior](https://pi.dev/packages/pi-jj-auto).
- Pi Free now deliberately delegates many providers to Pi built-ins and adds selected free views and otherwise missing providers. **Recommendation: optional; justify it through a concrete additional provider, not the word free.** [Provider boundary](https://pi.dev/packages/pi-free), [removed duplicate providers](https://github.com/apmantza/pi-free/blob/master/constants.ts).
- Pi Link enforces a stable host-version floor and refuses unsupported versions. **Recommendation: retain as a required dependency where Servitors uses it; do not remove based on direct command usage.** [Compatibility requirements](https://github.com/alvivar/pi-link).
- Servitors explicitly bundles Open Agents for worker launches and Pi Link for messaging. **Recommendation: do not remove bundled dependencies or mix their versions blindly. Whether the orchestration overhead improves task results is unproven externally.** [Local dependency implementation](/Users/darkawower/.pi/agent/git/github.com/Artawower/pi-servitors/src/runtime/dependencies.ts), [local manifest](/Users/darkawower/.pi/agent/git/github.com/Artawower/pi-servitors/package.json).

### Inferences

- A lean provider setup would keep native OpenAI Codex, native ZAI/OpenCode when needed, one Antigravity bridge, and add Alibaba/Claude subscription support only for the capabilities the native providers do not cover.
- Redundant provider removal is reviewable and low impact only after checking sessions or agent definitions for adapter-specific provider IDs. Redundancy alone should not be reported as an observed crash cause.

### Gaps

- No credentials were used and no live paid requests were made, so this research does not validate the user's subscription endpoints.
- No files outside these research notes were modified by this researcher.
