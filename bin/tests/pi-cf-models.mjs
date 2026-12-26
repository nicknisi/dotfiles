import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import test from "node:test";

const SCRIPT = resolve("bin/pi-cf-models");

test("pi-cf-models --policy-only derives window and compaction budgets from catalog tiers", () => {
  const dir = mkdtempSync(join(tmpdir(), "pi-cf-models-test-"));
  try {
    writeFileSync(
      join(dir, "models-store.json"),
      JSON.stringify({
        anthropic: {
          models: [
            { id: "claude-opus-5-6", contextWindow: 1_000_000, cost: {} },
            { id: "claude-sonnet-5-6", contextWindow: 1_000_000, cost: {} },
            // 100k tier should not trigger the >=200k long-context cliff rule
            { id: "claude-haiku-5-5", contextWindow: 1_000_000, cost: { tiers: [{ inputTokensAbove: 100_000 }] } },
            // dated snapshot ignored
            { id: "claude-opus-5-6-20261221", contextWindow: 1_000_000, cost: {} },
          ],
        },
        "cloudflare-ai-gateway": {
          models: [
            { id: "gpt-6.3-astra", contextWindow: 1_050_000, cost: { tiers: [{ inputTokensAbove: 272_000 }] } },
            { id: "gpt-6.4-astra", contextWindow: 1_050_000, cost: { tiers: [{ inputTokensAbove: 272_000 }] } },
            { id: "claude-opus-5-6", contextWindow: 1_000_000, cost: {} },
          ],
        },
        "openai-codex": {
          models: [
            { id: "gpt-6.3-astra", contextWindow: 272_000, cost: { tiers: [{ inputTokensAbove: 272_000 }] } },
            { id: "gpt-6.2-sol", contextWindow: 500_000, cost: { tiers: [{ inputTokensAbove: 272_000 }] } },
          ],
        },
        google: {
          models: [{ id: "gemini-4-neon", contextWindow: 1_048_576, cost: {} }],
        },
      }),
    );
    writeFileSync(
      join(dir, "models.json"),
      JSON.stringify({
        providers: {
          "cloudflare-ai-gateway": {
            models: [{ id: "grok-4.5", contextWindow: 266_384, cost: { tiers: [{ inputTokensAbove: 200_000 }] } }],
          },
          "cloudflare-google": {
            models: [
              { id: "gemini-4-neon", contextWindow: 1_048_576, cost: {} },
              { id: "gemini-3.1-pro-preview", contextWindow: 1_048_576, cost: {} },
            ],
          },
        },
      }),
    );
    writeFileSync(
      join(dir, "settings.json"),
      JSON.stringify({
        compaction: {
          enabled: true,
          keepRecentTokens: 30_000,
          modelOverrides: {
            "openrouter/custom-model": { reserveTokens: 123_456 },
            "anthropic/stale-old-model": { reserveTokens: 999 },
          },
          reserveTokens: 16_384,
        },
        defaultModel: "gemini-4-neon",
      }),
    );

    execFileSync(process.execPath, [SCRIPT, "--policy-only"], {
      env: { ...process.env, PI_CODING_AGENT_DIR: dir },
      encoding: "utf8",
    });

    const models = JSON.parse(readFileSync(join(dir, "models.json"), "utf8"));
    const settings = JSON.parse(readFileSync(join(dir, "settings.json"), "utf8"));

    // Metered 272k cliff -> 320k window + 64k reserve (compacts at 256k)
    assert.deepEqual(models.providers["cloudflare-ai-gateway"].modelOverrides["gpt-6.3-astra"], {
      contextWindow: 320_000,
    });
    assert.deepEqual(models.providers["cloudflare-ai-gateway"].modelOverrides["gpt-6.4-astra"], {
      contextWindow: 320_000,
    });
    assert.deepEqual(settings.compaction.modelOverrides["cloudflare-ai-gateway/gpt-6.4-astra"], {
      reserveTokens: 64_000,
    });

    // Custom hand-written grok-4.5 (266384 ctx, 200k cliff) -> compacts at 184k without rewriting models[]
    assert.equal(models.providers["cloudflare-ai-gateway"].modelOverrides["grok-4.5"], undefined);
    assert.deepEqual(settings.compaction.modelOverrides["cloudflare-ai-gateway/grok-4.5"], {
      reserveTokens: 266_384 - 184_000,
    });

    // Subscription route (openai-codex) -> 464k window + 64k reserve (compacts at 400k)
    assert.deepEqual(models.providers["openai-codex"].modelOverrides["gpt-6.3-astra"], { contextWindow: 464_000 });
    assert.deepEqual(models.providers["openai-codex"].modelOverrides["gpt-6.2-sol"], { contextWindow: 464_000 });
    assert.deepEqual(settings.compaction.modelOverrides["openai-codex/gpt-6.3-astra"], { reserveTokens: 64_000 });

    // 1M models without >=200k cliff (Opus 5.6, Sonnet 5.6, Haiku 5.5, Neon) -> compact at 600k
    assert.deepEqual(settings.compaction.modelOverrides["anthropic/claude-opus-5-6"], { reserveTokens: 400_000 });
    assert.deepEqual(settings.compaction.modelOverrides["anthropic/claude-sonnet-5-6"], { reserveTokens: 400_000 });
    assert.deepEqual(settings.compaction.modelOverrides["anthropic/claude-haiku-5-5"], { reserveTokens: 400_000 });
    assert.deepEqual(settings.compaction.modelOverrides["cloudflare-google/gemini-4-neon"], { reserveTokens: 448_576 });

    // Snapshots and previews skipped; non-policy providers preserved; stale policy entries pruned
    assert.equal(settings.compaction.modelOverrides["anthropic/claude-opus-5-6-20261221"], undefined);
    assert.equal(settings.compaction.modelOverrides["cloudflare-google/gemini-3.1-pro-preview"], undefined);
    assert.equal(settings.compaction.modelOverrides["anthropic/stale-old-model"], undefined);
    assert.deepEqual(settings.compaction.modelOverrides["openrouter/custom-model"], { reserveTokens: 123_456 });
    assert.equal(settings.defaultModel, "gemini-4-neon");
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test("pi-cf-models --policy-only enables supportsMidConvoEffort for Cloudflare gateway Anthropic models", () => {
  const dir = mkdtempSync(join(tmpdir(), "pi-cf-models-compat-test-"));
  try {
    writeFileSync(
      join(dir, "models-store.json"),
      JSON.stringify({
        anthropic: {
          models: [
            {
              id: "claude-opus-5-6",
              api: "anthropic-messages",
              contextWindow: 1_000_000,
              cost: {},
              compat: { forceAdaptiveThinking: true, supportsMidConvoEffort: true },
            },
            {
              id: "claude-fable-5-2",
              api: "anthropic-messages",
              contextWindow: 1_000_000,
              cost: {},
              compat: { forceAdaptiveThinking: true, supportsMidConvoEffort: true },
            },
            {
              id: "claude-opus-4-6",
              api: "anthropic-messages",
              contextWindow: 1_000_000,
              cost: {},
              compat: { forceAdaptiveThinking: true },
            },
          ],
        },
        "cloudflare-ai-gateway": {
          models: [
            {
              id: "claude-opus-5-6",
              api: "anthropic-messages",
              contextWindow: 1_000_000,
              cost: {},
              compat: { forceAdaptiveThinking: true, sendSessionAffinityHeaders: true },
            },
            {
              id: "claude-fable-5-2",
              api: "anthropic-messages",
              contextWindow: 1_000_000,
              cost: {},
              compat: { forceAdaptiveThinking: true, sendSessionAffinityHeaders: true },
            },
            {
              id: "claude-opus-4-6",
              api: "anthropic-messages",
              contextWindow: 1_000_000,
              cost: {},
              compat: { forceAdaptiveThinking: true, sendSessionAffinityHeaders: true },
            },
          ],
        },
      }),
    );
    writeFileSync(
      join(dir, "models.json"),
      JSON.stringify({
        providers: {
          "cloudflare-ai-gateway": {
            models: [
              // Hand-written entry already carries supportsMidConvoEffort -> no duplicate override needed
              {
                id: "claude-fable-5-2",
                api: "anthropic-messages",
                contextWindow: 1_000_000,
                cost: {},
                compat: { forceAdaptiveThinking: true, sendSessionAffinityHeaders: true, supportsMidConvoEffort: true },
              },
            ],
          },
        },
      }),
    );

    execFileSync(process.execPath, [SCRIPT, "--policy-only"], {
      env: { ...process.env, PI_CODING_AGENT_DIR: dir },
      encoding: "utf8",
    });

    const models = JSON.parse(readFileSync(join(dir, "models.json"), "utf8"));
    assert.deepEqual(models.providers["cloudflare-ai-gateway"].modelOverrides["claude-opus-5-6"], {
      compat: { supportsMidConvoEffort: true },
    });
    assert.equal(models.providers["cloudflare-ai-gateway"].modelOverrides["claude-fable-5-2"], undefined);
    assert.equal(models.providers["cloudflare-ai-gateway"].modelOverrides["claude-opus-4-6"], undefined);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
