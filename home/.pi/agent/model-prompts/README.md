# Per-Model Prompt Overlays

Files in this directory (`*.md`, excluding `README.md`) inject model-specific prompting guidance into Pi's `model_guidance` system prompt section via `~/.pi/agent/extensions/model-prompts.ts`.

Keep `~/.pi/agent/APPEND_SYSTEM.md` strictly model-agnostic (operating discipline, writing style, git/PR rules). Put guidance that only applies to a specific model family or release here so old rules never leak into newer models.

## How matching works

Only the **single most specific** matching file is injected per turn. Writing a newer release file (for example `claude-5-6.md`) replaces any broader fallback (like `claude.md`) instead of piling old rules on top.

Each file matches by its filename stem by default, or by an optional YAML frontmatter `match:` field:

```markdown
---
match: [claude-opus-5-6, claude-sonnet-5-6]
---
Keep tool calls direct...
```

Specificity order (highest wins):

1. Exact `provider/model-id` (e.g. `cloudflare-google/gemini-4-neon`)
2. Wildcard `provider/pattern` (e.g. `anthropic/claude-*-5-6`)
3. Exact `model-id` (e.g. `claude-opus-5-6`)
4. Wildcard `model-id` pattern (e.g. `claude-*-5-6`)
5. Boundary prefix on `model-id` (`-`, `.`, `/`; e.g. `gemini-4` matches `gemini-4-neon`, `gpt-6` matches `gpt-6.3-astra`)
6. Exact `provider` (e.g. `anthropic`)

Run `/model-prompt` in Pi to see which file is active for the current model, or `/reload` after editing files here.
