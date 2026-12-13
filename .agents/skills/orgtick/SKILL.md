---
name: orgtick
description: Audit Org WEIGHT values and property drawers, or verify orgtick ranking, task creation, navigation and display after Emacs changes.
---

# Orgtick validation

Keep the audit read-only. For task data, inspect the requested files or subtree. For an agenda-wide audit, resolve `org-agenda-files` in the configured Emacs session, including directory entries. If the file set is unavailable, ask for paths. Run editing commands only on temporary fixtures.

## Task data

Use Org's parser with each file's TODO keywords. Check every headline, including containers and completed tasks. Inspect the actual drawer as well as the value returned by `org-entry-get` without inheritance: a lookup alone can miss duplicate or misplaced properties. Exclude examples, source blocks and quoted content.

- A missing WEIGHT is valid and ranks as zero. A present value must be a non-negative decimal integer using ASCII digits. Flag empty, signed, fractional, additive (`WEIGHT+`) and duplicate values.
- Expect one local `:WEIGHT: 2` style line inside the heading's `:PROPERTIES:` … `:END:` drawer immediately after the heading and optional planning line. Accept Org indentation and alignment spaces. Report orphan lines, unclosed drawers and misplaced drawers separately from bad numbers.
- File order is not a ranking invariant. Only check descending sibling order when verifying a requested reorder. Check that children, body text and properties travel with the parent and equal weights retain their order.

## Package behavior

From the Kaizen root run `emacs -Q --batch -l tests/emacs-orgtick.el -f ert-run-tests-batch-and-exit`. Compare `dotfiles/dot_emacs.d/orgtick.el` and the Org task weights block in `dotfiles/dot_emacs.d/README.org` with these invariants:

- Find and increment offer only the exact `TODO` state. Rank by descending numeric weight within file groups. Ungrouped completion keeps the file name in each row and ranks globally.
- Distinguish identical titles by location. A selected task opens its exact heading. Completion uses the Org level face without stars, `org-tag` for tags and no explicit font sizes. Agenda and TODO views show stored weights. In agenda source buffers the weight is a display overlay, never text added to the heading.
- Increment only the selected task's local value. A new task starts at 1 under a heading without a TODO keyword. Quitting the destination prompt uses the configured inbox or agenda `inbox.org`; quitting the task prompt writes nothing.
- Setting a weight from body text edits its containing heading. Invalid edits leave the file unchanged.

Report coverage, counts and each finding as `file:line — observed → expected`. Include unverified checks and the reason. Avoid copying unrelated agenda content into the report.
