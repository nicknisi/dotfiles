import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, realpathSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import test from "node:test";
import { pathToFileURL } from "node:url";

const extPath = resolve("home/.pi/agent/extensions/model-prompts.ts");

function resolvePiDist() {
  if (process.env.PI_CODING_AGENT_DIST) return process.env.PI_CODING_AGENT_DIST;
  const piBin = realpathSync(execFileSync("which", ["pi"], { encoding: "utf8" }).trim());
  const candidates = [
    join(dirname(dirname(piBin)), "@earendil-works", "pi-coding-agent", "dist", "index.js"),
    join(dirname(piBin), "index.js"),
  ];
  const found = candidates.find((p) => existsSync(p));
  assert.ok(found, `Could not locate pi-coding-agent dist/index.js from ${piBin}`);
  return found;
}

test("model-prompts picks the single most specific matching overlay and ignores README", async () => {
  const dir = mkdtempSync(join(tmpdir(), "model-prompts-test-"));
  const promptsDir = join(dir, "model-prompts");
  try {
    mkdirSync(promptsDir, { recursive: true });
    writeFileSync(join(promptsDir, "README.md"), "# ignored\n");
    writeFileSync(join(promptsDir, "claude.md"), "generic claude rule\n");
    writeFileSync(
      join(promptsDir, "claude-5-6.md"),
      "---\nmatch: [claude-opus-5-6, claude-sonnet-5-6]\n---\n5.6 specific rule\n",
    );
    writeFileSync(join(promptsDir, "gemini-4.md"), "gemini 4 family rule\n");
    writeFileSync(
      join(promptsDir, "neon-gateway.md"),
      "---\nmatch: cloudflare-google/gemini-4-neon\n---\nexact gateway neon rule\n",
    );

    const { DefaultResourceLoader, SettingsManager } = await import(pathToFileURL(resolvePiDist()).href);
    const saved = process.env.PI_CODING_AGENT_DIR;
    process.env.PI_CODING_AGENT_DIR = dir;
    try {
      const settingsManager = SettingsManager.inMemory();
      const loader = new DefaultResourceLoader({
        cwd: dir,
        agentDir: dir,
        settingsManager,
        noExtensions: true,
        noSkills: true,
        noPromptTemplates: true,
        noThemes: true,
        additionalExtensionPaths: [extPath],
      });
      await loader.reload();
      const loaded = loader.getExtensions();
      assert.equal(loaded.errors.length, 0, JSON.stringify(loaded.errors));

      const ext = loaded.extensions[0];
      assert.ok(ext);
      const handlers = ext.handlers.get("before_agent_start") ?? [];
      assert.equal(handlers.length, 1);

      const run = async (provider, id) => {
        const sections = { model_guidance: "stale" };
        await handlers[0]({ systemPromptOptions: { sections } }, { model: { provider, id } });
        return sections.model_guidance;
      };

      // Newer 5.6 overlay replaces generic claude.md rather than stacking
      assert.equal(await run("anthropic", "claude-opus-5-6"), "5.6 specific rule");
      assert.equal(await run("anthropic", "claude-sonnet-5-6"), "5.6 specific rule");
      // Older claude falls back to claude.md
      assert.equal(await run("anthropic", "claude-opus-5-5"), "generic claude rule");
      // Exact provider/model beats family prefix
      assert.equal(await run("cloudflare-google", "gemini-4-neon"), "exact gateway neon rule");
      assert.equal(await run("google", "gemini-4-neon"), "gemini 4 family rule");
      // Unmatched model clears stale model_guidance
      assert.equal(await run("openai-codex", "gpt-6.3-astra"), undefined);
    } finally {
      if (saved === undefined) delete process.env.PI_CODING_AGENT_DIR;
      else process.env.PI_CODING_AGENT_DIR = saved;
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
