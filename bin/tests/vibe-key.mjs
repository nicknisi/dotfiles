import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { existsSync, mkdtempSync, realpathSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import test from "node:test";
import { setTimeout as sleep } from "node:timers/promises";
import { pathToFileURL } from "node:url";

const extPath = resolve("home/.pi/agent/extensions/vibe-key.ts");

const WHEEL_UP = "\x1b[<64;5;5M";
const WHEEL_DOWN = "\x1b[<65;5;5M";
const UP = { data: "\x1b[A" };
const DOWN = { data: "\x1b[B" };
const ENTER = { data: "\r" };
const CYCLE_MODEL = { data: "\x02" };
const CONSUMED = { consume: true };
const KNOB_PRESS = "\x1d"; // Ctrl+]
const KNOB_PRESS_KITTY = "\x1b[93;5u";
const KNOB_RELEASE_KITTY = "\x1b[93;5:3u";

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

test("vibe-key maps the knob by context: chat, open question, picker", async () => {
  const dir = mkdtempSync(join(tmpdir(), "vibe-key-test-"));
  const saved = process.env.PI_CODING_AGENT_DIR;
  process.env.PI_CODING_AGENT_DIR = dir;
  try {
    const { DefaultResourceLoader, SettingsManager, createEventBus } = await import(
      pathToFileURL(resolvePiDist()).href
    );
    const eventBus = createEventBus();
    const loader = new DefaultResourceLoader({
      cwd: dir,
      agentDir: dir,
      settingsManager: SettingsManager.inMemory(),
      eventBus,
      noExtensions: true,
      noSkills: true,
      noPromptTemplates: true,
      noThemes: true,
      additionalExtensionPaths: [extPath],
    });
    await loader.reload();
    const loaded = loader.getExtensions();
    assert.equal(loaded.errors.length, 0, JSON.stringify(loaded.errors));

    // The extension gets the TUI through a widget factory registered on session_start.
    let factory;
    const [onSessionStart] = loaded.extensions[0].handlers.get("session_start") ?? [];
    assert.ok(onSessionStart);
    await onSessionStart({}, { hasUI: true, mode: "tui", ui: { setWidget: (_name, f) => (factory = f) } });
    assert.ok(factory);

    let focused = null;
    let following = true;
    let jumpsToBottom = 0;
    const viewportListener = () => undefined;
    const tui = {
      inputListeners: new Set([viewportListener]),
      addInputListener: () => assert.fail("should reorder inputListeners instead"),
      getFocusedComponent: () => focused,
      isOverlayFocused: () => false,
      get isFollowingOutput() {
        return following;
      },
      scrollToBottom() {
        jumpsToBottom++;
        following = true;
      },
    };
    const widget = factory(tui);
    const [handler] = tui.inputListeners;
    assert.notEqual(handler, viewportListener, "must run before Pi's viewport handler, which eats wheel events");
    assert.equal(tui.inputListeners.size, 2);

    // Chat: the wheel is left to scroll the transcript; the press cycles the model at the bottom.
    assert.equal(handler(WHEEL_UP), undefined);
    assert.deepEqual(handler(KNOB_PRESS), CYCLE_MODEL);
    assert.deepEqual(handler(KNOB_PRESS_KITTY), CYCLE_MODEL);
    assert.deepEqual(handler(KNOB_RELEASE_KITTY), CONSUMED);
    following = false;
    assert.deepEqual(handler(KNOB_PRESS), CONSUMED);
    assert.equal(jumpsToBottom, 1);

    // Open question: one selection step per detent, inverted, and the press confirms.
    eventBus.emit("ask-user-question:blocked", { active: true, toolCallId: "t1" });
    assert.deepEqual(handler(WHEEL_UP), DOWN);
    assert.deepEqual(handler(WHEEL_UP), CONSUMED, "burst from the same detent is swallowed");
    assert.deepEqual(handler(WHEEL_DOWN), UP, "reversing is immediate");
    await sleep(100);
    assert.deepEqual(handler(WHEEL_DOWN), UP, "next detent after the cooldown");
    assert.deepEqual(handler(KNOB_PRESS), ENTER);
    eventBus.emit("ask-user-question:blocked", { active: false, toolCallId: "t1" });
    assert.equal(handler(WHEEL_UP), undefined);

    // Pickers are recognized from the focused component, without any event.
    focused = { capturesViewportInput: true };
    assert.deepEqual(handler(WHEEL_UP), DOWN);
    assert.deepEqual(handler(KNOB_PRESS), ENTER);

    widget.dispose();
    assert.deepEqual([...tui.inputListeners], [viewportListener]);
  } finally {
    if (saved === undefined) delete process.env.PI_CODING_AGENT_DIR;
    else process.env.PI_CODING_AGENT_DIR = saved;
    rmSync(dir, { recursive: true, force: true });
  }
});
