---
name: onboard-model
description: Onboard a newly released AI model into the dotfiles Pi setup. Use when the user announces a new model drop, shares a prompting playbook or release thread, or asks to tune Pi for a new model.
---

# Onboard a new model

Adapt the dotfiles Pi setup (`~/Developer/dotfiles`) for a new model release without accumulating stale rules or hardcoded ID lists. Mechanical budgets and capability matching live in code; this workflow aligns catalog metadata, checks prompt overlays, and prunes obsolete instructions.

## 1. Inspect the model and source material

- Read any URL, thread, or prompting playbook the user provided (use `link-reader` for X/Reddit/docs).
- Inspect `~/.pi/agent/models-store.json` (and `~/.pi/agent/models.json`) for the new model's real metadata across providers: `api`, `contextWindow`, `maxTokens`, `cost.tiers`, `thinkingLevelMap`, `input`, and `compat`.
- Verify whether the model is already in `models-store.json`. If it is missing, note that `pi update` or a provider catalog refresh is needed first.

Completion criterion: exact provider routes, context window, pricing cliffs, and concrete behavioral changes from the release material are verified from primary sources.

## 2. Sync mechanical config via code

Run the policy sync script instead of hand-editing `compaction.modelOverrides` or `models.json` overrides:

```bash
bin/pi-cf-models --dry-run          # or --policy-only --dry-run when offline
```

- Confirm the dry run produces expected `contextWindow` and `reserveTokens` values for the new model (metered `>=200k` price cliff capped at `cliff - 16k` compaction; `openai-codex` at 464k / 400k compaction; `>=800k` models without a lower cliff compacting at 600k).
- Apply with `bin/pi-cf-models` (or `--policy-only` offline) once the dry run looks right.
- Verify rule-based extensions still match the new model without hardcoding its ID:
  - `@nicknisi/pi-fast` (`~/Developer/pi-extensions/packages/fast/fast.ts`): confirm family/version rules handle Fast mode or Google tier cleanly.
  - `@fitchmultz/pi-apply-edits`: check whether the new model's family receives the intended edit-tool preference (`apply_patch` vs. `replace_text`).
  - `home/.pi/agent/configs/model-switch.json` and `home/.pi/agent/configs/llm-council.json`: update `model-switch.json` only if the user cycles to this model; keep `llm-council.json` on portable family aliases (`astra`, `fable`, `neon`).

Completion criterion: `bin/pi-cf-models` synced cleanly and every rule-based extension matches the model without adding static point-release IDs.

## 3. Audit and prune prompt overlays

Read `home/.pi/agent/APPEND_SYSTEM.md` and every file in `home/.pi/agent/model-prompts/`.

- Keep `home/.pi/agent/APPEND_SYSTEM.md` strictly model-agnostic (operating discipline, writing style, git/PR workflow). Move any model-specific workaround discovered there into `home/.pi/agent/model-prompts/`.
- Triage hard rules (`never`, `always`, `must`, `don't`) across `APPEND_SYSTEM.md`, `model-prompts/`, and active project `AGENTS.md`/`CLAUDE.md` files: classify each into deny rule, hook, CI check, or prose-only judgment call, remove all-caps emphasis, make sure every kept rule states *why* it exists, and report any non-negotiable prose rules that should move into deterministic enforcement.
- Check whether existing `model-prompts/*.md` rules conflict with the new model's playbook or became no-ops that the new model follows by default.
- Write or update a targeted overlay in `home/.pi/agent/model-prompts/<name>.md` (with `match:` frontmatter when one playbook spans sibling models like `[claude-opus-5-6, claude-sonnet-5-6]`). Remember that `extensions/model-prompts.ts` injects only the **single most specific** matching file, so a release-specific file cleanly supersedes older family rules without stacking sediment.
- Keep overlay files terse (only positive, behavioral directives proven to change output versus the model's default). Skip creating a file when the release introduces no actionable prompt delta.

Completion criterion: zero conflicting or redundant rules remain across `APPEND_SYSTEM.md` and `model-prompts/`, and every new line earns its context window.

## 4. Verify and hand off

Run automated checks before reporting done:

```bash
node --test bin/tests/pi-cf-models.mjs bin/tests/model-prompts.mjs
```

Verify the extension loads cleanly and resolves the expected overlay and compaction threshold for the new model (in Pi, run `/reload` then `/model-prompt`).

Present a concise summary of what changed (synced budgets, prompt overlay diff, pruned rules) and ask before changing `defaultModel`, committing, or pushing.
