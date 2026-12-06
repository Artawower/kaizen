# Memory, code feedback, and fallback effectiveness

Research date: 2026-12-06. Scope: the installed versions, not simply the newest development branches. Recommendations below are judgments; package downloads and stars are not treated as effectiveness measurements.

## Which installed extensions are maintained and compatible?

### Takeaway

Lens and Context View have recent published releases. Observational Memory's published package predates an essential compatibility fix that is present only on its development branch. This is a stronger reason to disable the installed memory package than the historical local crash.

### Cited Findings

- **pi-lens 4.5.3:** published 2026-11-27. The package declares the compiled entry `dist/index.js`; the public requirements are Node >=22.19 and Pi >=0.86.1. This supports current compatibility but does not establish a coding success-rate improvement. [Package and requirements](https://pi.dev/packages/pi-lens).
- **pi-context-view 0.9.0:** published 2026-11-27. It exposes context composition and injected instructions; its documentation says it adds no model context and can inspect an initial context using a request-free silent probe. These are maintainer claims, not an independent performance audit. [Package](https://pi.dev/packages/pi-context-view).
- **pi-provider-fallback 1.0.4:** last published 2026-06-22. It changes to configured fallback models after eligible errors, with optional compaction when moving to a smaller window. It does not improve the original model's reasoning. [Package](https://pi.dev/packages/pi-provider-fallback).
- **pi-observational-memory 3.1.4:** published 2026-09-20; still the npm package shown by the official catalogue. [Package](https://pi.dev/packages/pi-observational-memory).
- The memory maintainer explicitly sought additional maintainers on 2026-11-06 because work left insufficient maintenance time. Volunteers responded on Nov 7 and Nov 22; the maintainer said on Nov 9 that a volunteer would be added. A Nov 28 commenter said they had used it daily for months. Thus this is a real maintenance risk, not evidence the project is entirely abandoned or universally disliked. [Issue 112](https://github.com/elpapi42/pi-observational-memory/issues/112).
- **Confirmed installed-memory incompatibility:** issue 82, opened 2026-09-21, names 3.1.4 and documents worker prompts passed through the removed `AgentContext.systemPrompt` field, and turn caps implemented with removed `shouldStopAfterTurn`; Pi >=0.87 expects transcript system messages and `finishTurn`. The result can be missing worker instructions and unenforced `agentMaxTurns`. [Issue 82](https://github.com/elpapi42/pi-observational-memory/issues/82).
- Fix PR 83 was merged **2026-09-23**, three days after the published package. It explicitly migrates the prompts and turn caps and adds coverage. Therefore a merged issue does not mean the installed npm 3.1.4 contains its fix. [PR 83](https://github.com/elpapi42/pi-observational-memory/pull/83).
- Read-only local inspection confirms that exact incompatibility remains: installed `src/agents/observer/agent.ts:208`, `reflector/agent.ts:189`, and `dropper/agent.ts:256` use `shouldStopAfterTurn`; the installed Pi 1.8 agent-core runtime calls `config.finishTurn` at `dist/agent-loop.js:155,184`, and contains no `shouldStopAfterTurn` reference. [Installed observer](/Users/darkawower/.pi/agent/npm/node_modules/pi-observational-memory/src/agents/observer/agent.ts:208), [installed reflector](/Users/darkawower/.pi/agent/npm/node_modules/pi-observational-memory/src/agents/reflector/agent.ts:189), [installed dropper](/Users/darkawower/.pi/agent/npm/node_modules/pi-observational-memory/src/agents/dropper/agent.ts:256).
- **Condensed Milk 1.14.0:** its installed changelog dates the release **2026-11-19**. It documents fixes based on another operator's telemetry, including misleading recall regex errors, forced-system-prompt cache breakage, side-request classification and model confusion about placeholders. The web-fetched GitHub changelog was stale at 1.10.0/Apr 30, so do not present that web snapshot as the current last-update date. [Installed changelog](/Users/darkawower/.pi/agent/npm/node_modules/@tomooshi/condensed-milk-pi/CHANGELOG.md:5).

### Inferences

- Disable installed memory 3.1.4 now: this is a narrow, confirmed compatibility problem, not a judgment based on popularity. It does not prove memory caused today's PiG termination.
- A future memory re-enable needs a release or pinned upstream commit containing PR 83 and a worker-loop smoke test on the actual host. The user has not authorized an upstream modification or a development-branch upgrade.
- Release recency is useful maintenance evidence, but cannot prove an extension improves agent outcomes.

### Gaps

- Exact current last GitHub commit timestamps were not consistently accessible; report verified published dates rather than guessing from crawl dates.

## What independent evidence supports real effectiveness?

### Takeaway

There are credible user reports and concrete bug fixes, but almost no broad, independent controlled comparisons for these exact package versions. Condensed Milk has the strongest quantitative evidence found, but it is maintainer-run replay evidence about cost, not a controlled coding-quality benchmark.

### Cited Findings

- **Lens:** a real user reported severe CPU/TUI stalls on small TypeScript edits in 3.8.45 on 2026-05-26. The maintainer shipped bounded diagnostics and lifecycle fixes; the original reporter confirmed on **May 28** that the new code fixed it. This is positive maintenance evidence and a resolved performance problem, not a current 4.5.3 failure. [Issue 104](https://github.com/apmantza/pi-lens/issues/104).
- Another Lens report isolated headless answer-then-hang to Lens 3.8.74 on 2026-08-08 after bisecting 15 packages. It is closed. The report openly states its investigation was AI-assisted and reviewed by the user. Do not count it as an independent scientific evaluation, or presume it affects 4.5.3. [Issue 1174](https://github.com/apmantza/pi-lens/issues/1174).
- **Condensed Milk:** the maintainer reports replaying 38 sessions / 51,472 calls over 30 days against 1.12.0, finding 11.9% lower cost at Opus 5.5 cache prices, a reported interval of -21% to -5%, and byte-identical recall for 8,314 masked calls. It also reports 2-4% additional invalidation of earlier thinking blocks. This compares two compressor versions; it is NOT compressor versus stock Pi and NOT evidence of better task success. Live session-level A/B telemetry is offered, but completed controlled quality results were not found. [Project README](https://github.com/tomooshi/condensed-milk-pi).
- A user reported that masked-output wording misled fresh agents into inventing failure theories on **2026-04-21**; the issue is closed, and the 1.9 changelog documents the wording fix. This shows a genuine cognitive cost of masking and a response to feedback. [Issue 2](https://github.com/tomooshi/condensed-milk-pi/issues/2).
- **Context View:** a Sep 11 issue praised its context display over Claude Code's built-in display; separate users added thanks on Sep 27 and Oct 25. These are independent positive anecdotes about visibility and UX, not claims that agents solve more tasks. [Issue 4](https://github.com/dimk90/pi-context-view/issues/4).
- **Memory:** an independent deployment maintainer documents that 3.1.4's compatibility fixes were not in the published tag and pins development commits, explicitly distinguishing API checks from actual runtime witnessing. [Deployment changelog](https://gitea.jordbo.se/joakimp/pi-devbox/blame/commit/0d0adc162c94534b6eebbae7d2c7c1c18a2a3169/CHANGELOG.md).
- A competitor's self-run memory comparison uses one authored scenario and three continuations per arm; importantly its Observational Memory arm is a **V2 fork**, so the numbers do not evaluate installed V3 3.1.4. Do not use its percentages to condemn or endorse this installation. [Session Owl benchmark description](https://pi.dev/packages/avtc-pi-session-owl?name=pi+i&page=10).
- **Fallback:** no independent published reviews were found; a third-party listing explicitly has zero reviews. It records last push 2026-08-07, but this is aggregator metadata, lower confidence than the verified npm publication date. [Piext listing](https://piext.tech/packages/pi-provider-fallback/).

### Inferences

- **Lens: keep, moderate confidence.** Compiler/LSP/formatter feedback has a direct, inspectable mechanism. Maintenance responsiveness is demonstrated, although a measured net success-rate gain for this package was not found. Tune expensive background features rather than assume all are beneficial.
- **Condensed Milk: optional controlled experiment, moderate confidence in cost evidence, low confidence in net quality effect.** Do not blindly disable it solely because it changes context; the current package contains field-driven fixes. Do not claim 52% package-specific savings from the general JetBrains masking paper.
- **Context View: keep as an on-demand diagnostic, moderate confidence.** Its benefit is understanding context, not automatic improvement of model answers. There is actual positive external feedback and no demonstrated model-context overhead.
- **Fallback: optional resilience feature, low external validation.** Its benefit exists only with configured acceptable replacement models. A weaker fallback can increase availability while reducing result quality.

### Gaps

- No replicated coding task-success benchmarks were found for installed Lens, Context View, Fallback, or Observational Memory 3.1.4.
- No reliable controlled evidence was found that running both Condensed Milk and Observational Memory improves results versus stock Pi.
- Search results for a similarly named Chrome educational extension called Pi Lens were excluded as unrelated.

## Which reported problems apply to this installation?

### Takeaway

The strongest actionable finding is the installed-memory API mismatch. Several alarming open or historical reports must explicitly be excluded from accusations about this exact installation.

### Cited Findings

- Memory issue 102 explicitly says the **published 3.1.4 is not affected** by its dropper-never-drops regression; it affects later development commits. Do not cite this issue as evidence against installed 3.1.4. [Issue 102](https://github.com/elpapi42/pi-observational-memory/issues/102).
- Open memory issue 113, **2026-11-11**, documents missing per-worker `sessionId` cache-routing hints and proposes per-stage keys. It identifies a plausible source of poorer caching; it supplies tests and a DeepSeek smoke test, but not a measured universal financial penalty. [Issue 113](https://github.com/elpapi42/pi-observational-memory/issues/113).
- Memory issue 22 includes a Sep 19 analysis of stale-context warnings during session replacement. The analyst describes that particular case as benign: in-flight results from the abandoned session are discarded, not corrupted memory in the new session. [Issue 22](https://github.com/elpapi42/pi-observational-memory/issues/22).
- Local fallback inspection found no default `~/.pi/agent/extensions/provider-fallback.json`. The installed loader defaults to `{enabled:false, providers:{}}` if the file is missing. An environment override can change that path, so verify `PI_PROVIDER_FALLBACK_CONFIG` before asserting it is disabled in every user shell. [Installed loader](/Users/darkawower/.pi/agent/npm/node_modules/pi-provider-fallback/provider-fallback.ts:37).

### Inferences

- Current memory recommendation: **disable** until compatibility is deliberately restored; confidence high on the incompatibility, not on causation of today's PiG exit.
- Current Lens recommendation: **keep**; no new evidence supports an immediate blanket disable of 4.5.3.
- Current Context View recommendation: **optional/on-demand**, not useless and not a demonstrated crash source.
- Current Condensed Milk recommendation: **retain for a measured A/B or make optional**, not proven-bad. Evaluate cache writes, rereads, failed edits and completed-task quality, not only token counts.
- Current Fallback recommendation: **remove from always-loaded base if no plan is configured**, or explicitly configure it; that is an operational judgment rather than a proven defect.

### Gaps

- No authenticated model requests or new extension code executions were performed. No home or repository configuration was changed by this researcher.
