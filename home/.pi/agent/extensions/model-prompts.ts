import { existsSync, readdirSync, readFileSync } from "node:fs";
import { homedir } from "node:os";
import { basename, join } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

function resolveAgentDir(): string {
  const envDir = process.env.PI_CODING_AGENT_DIR;
  if (!envDir) return join(homedir(), ".pi", "agent");
  if (envDir === "~") return homedir();
  if (envDir.startsWith("~/")) return join(homedir(), envDir.slice(2));
  return envDir;
}

export interface PromptRule {
  file: string;
  patterns: string[];
  body: string;
}

const FRONTMATTER_RE = /^---\r?\n([\s\S]*?)\r?\n---\r?\n?/;
const BOUNDARY_CHARS = new Set(["-", ".", "/"]);

/** Parse optional `match:` frontmatter (string, inline list, or YAML bullet list). */
export function parsePromptFile(file: string, raw: string): PromptRule | undefined {
  const stem = basename(file, ".md").trim().toLowerCase();
  let body = raw;
  let patterns: string[] = [];

  const fm = FRONTMATTER_RE.exec(raw);
  if (fm) {
    body = raw.slice(fm[0].length);
    const lines = fm[1].split(/\r?\n/);
    let inMatchList = false;
    for (const line of lines) {
      const keyMatch = /^match\s*:\s*(.*)$/i.exec(line.trim());
      if (keyMatch) {
        const rest = keyMatch[1].trim();
        if (rest.startsWith("[") && rest.endsWith("]")) {
          patterns.push(
            ...rest
              .slice(1, -1)
              .split(",")
              .map((s) => s.trim().replace(/^['"]|['"]$/g, "").toLowerCase())
              .filter(Boolean),
          );
          inMatchList = false;
        } else if (rest) {
          patterns.push(rest.replace(/^['"]|['"]$/g, "").toLowerCase());
          inMatchList = false;
        } else {
          inMatchList = true;
        }
        continue;
      }
      if (inMatchList) {
        const item = /^\s*-\s+(.+)$/.exec(line);
        if (item) {
          patterns.push(item[1].trim().replace(/^['"]|['"]$/g, "").toLowerCase());
        } else if (line.trim() !== "") {
          inMatchList = false;
        }
      }
    }
  }

  body = body.trim();
  if (!body) return undefined;
  if (patterns.length === 0) patterns = [stem];
  return { file, patterns, body };
}

function wildcardToRegex(pattern: string): RegExp {
  const escaped = pattern.replace(/[.+?^${}()|[\]\\]/g, "\\$&").replace(/\*/g, ".*");
  return new RegExp(`^${escaped}$`);
}

/**
 * Score a single pattern against (provider, id). Returns 0 on mismatch.
 * Higher specificity wins so a newer release file cleanly replaces a family rule.
 */
export function scorePattern(pattern: string, provider: string, id: string): number {
  const p = pattern.trim().toLowerCase();
  const prov = provider.toLowerCase();
  const mod = id.toLowerCase();
  if (!p) return 0;

  if (p.includes("/")) {
    const full = `${prov}/${mod}`;
    if (!p.includes("*")) return full === p ? 4000 + p.length : 0;
    return wildcardToRegex(p).test(full) ? 3500 + p.replace(/\*/g, "").length : 0;
  }

  if (p.includes("*")) {
    return wildcardToRegex(p).test(mod) ? 2500 + p.replace(/\*/g, "").length : 0;
  }

  if (mod === p) return 3000 + p.length;
  if (mod.startsWith(p) && BOUNDARY_CHARS.has(mod[p.length] ?? "")) return 2000 + p.length;
  if (prov === p) return 1000 + p.length;
  return 0;
}

export function loadPromptRules(dir: string): PromptRule[] {
  if (!existsSync(dir)) return [];
  const rules: PromptRule[] = [];
  for (const name of readdirSync(dir).sort()) {
    if (!name.endsWith(".md") || name.startsWith(".") || name.toLowerCase() === "readme.md") continue;
    try {
      const parsed = parsePromptFile(name, readFileSync(join(dir, name), "utf8"));
      if (parsed) rules.push(parsed);
    } catch {
      // Ignore unreadable files rather than failing session startup.
    }
  }
  return rules;
}

export function matchPromptRule(
  rules: readonly PromptRule[],
  provider: string,
  id: string,
): PromptRule | undefined {
  let best: PromptRule | undefined;
  let bestScore = 0;
  for (const rule of rules) {
    for (const pattern of rule.patterns) {
      const score = scorePattern(pattern, provider, id);
      if (score > bestScore) {
        bestScore = score;
        best = rule;
      }
    }
  }
  return best;
}

export default function modelPromptsExtension(pi: ExtensionAPI): void {
  const promptsDir = () => join(resolveAgentDir(), "model-prompts");
  let rules: PromptRule[] = loadPromptRules(promptsDir());

  pi.on("session_start", () => {
    rules = loadPromptRules(promptsDir());
  });

  pi.on("before_agent_start", (event, ctx) => {
    const model = ctx.model;
    const matched = model ? matchPromptRule(rules, model.provider, model.id) : undefined;
    if (matched) {
      event.systemPromptOptions.sections.model_guidance = matched.body;
    } else {
      delete event.systemPromptOptions.sections.model_guidance;
    }
  });

  pi.registerCommand("model-prompt", {
    description: "Show which per-model prompt overlay is active for the current model",
    handler: async (_args, ctx) => {
      rules = loadPromptRules(promptsDir());
      const model = ctx.model;
      if (!model) {
        ctx.ui.notify("No active model.", "info");
        return;
      }
      const matched = matchPromptRule(rules, model.provider, model.id);
      ctx.ui.notify(
        matched
          ? `Active model prompt for ${model.provider}/${model.id}: model-prompts/${matched.file}`
          : `No model prompt overlay matched ${model.provider}/${model.id} (${rules.length} files loaded).`,
        "info",
      );
    },
  });
}
