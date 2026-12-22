import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";
import {
  type Component,
  isKeyRelease,
  isKeyRepeat,
  matchesKey,
  type TUI,
  type TuiInputListener,
  type TuiInputListenerResult,
} from "@earendil-works/pi-tui";

// Ulanzi AU05 Vibe Key knob for Pi: turning it sends scroll-wheel events and pressing it sends Ctrl+]
// (set in the Ulanzi Studio profile). In questions and pickers the wheel moves the selection and the
// press confirms; in chat the wheel scrolls and the press jumps to the bottom, then cycles the model.
const UP_ARROW = "\x1b[A";
const DOWN_ARROW = "\x1b[B";
const ENTER_KEY = "\r";
// Matches `model-switch.cycleForward` in ~/.pi/agent/keybindings.json.
const CYCLE_MODEL_KEY = "\x02";
const SGR_MOUSE_RE = /^\x1b\[<(\d+);(\d+);(\d+)[Mm]$/;
// macOS/Rex emits a burst of wheel lines per physical detent; swallow duplicates within this window.
const WHEEL_COOLDOWN_MS = 85;
const PICKER_CLASS_NAMES = new Set(["ExtensionSelectorComponent", "SectionPicker"]);

export interface VibeKeyTui {
  getFocusedComponent(): Component | null;
  isOverlayFocused?(): boolean;
  isFollowingOutput?: boolean;
  scrollToBottom?(): void;
  addInputListener(listener: TuiInputListener): () => void;
  inputListeners?: Set<TuiInputListener>;
}

export interface VibeKeyState {
  activeQuestions: Set<string>;
}

/** Parse an SGR or X10 vertical mouse wheel sequence into -1 (up) or 1 (down). */
export function parseWheelDirection(data: string): -1 | 1 | undefined {
  const sgr = SGR_MOUSE_RE.exec(data);
  if (sgr) {
    const button = Number.parseInt(sgr[1], 10);
    if ((button & 64) === 0) return undefined;
    const dir = button & 3;
    if (dir === 0) return -1;
    if (dir === 1) return 1;
    return undefined;
  }
  if (data.length === 6 && data.startsWith("\x1b[M")) {
    const button = data.charCodeAt(3) - 32;
    if ((button & 64) === 0) return undefined;
    const dir = button & 3;
    if (dir === 0) return -1;
    if (dir === 1) return 1;
  }
  return undefined;
}

function isPickerComponent(component: Component | null): boolean {
  if (!component) return false;
  return (
    component.capturesViewportInput === true ||
    PICKER_CLASS_NAMES.has(component.constructor?.name ?? "")
  );
}

/**
 * Prepend a listener so it runs before TuiAltScreen's viewport handler, which
 * otherwise consumes mouse wheel sequences before extension listeners see them.
 */
// shortcut: reaches into TuiBase.inputListeners Set because pi-tui has no public wheel-capture or prepend hook; replace if pi-tui adds one.
export function prependInputListener(tui: VibeKeyTui, listener: TuiInputListener): () => void {
  const listeners = tui.inputListeners;
  if (!(listeners instanceof Set)) {
    return tui.addInputListener(listener);
  }
  const existing = [...listeners];
  listeners.clear();
  listeners.add(listener);
  for (const fn of existing) {
    if (fn !== listener) listeners.add(fn);
  }
  return () => {
    listeners.delete(listener);
  };
}

export function createVibeKeyInputHandler(
  tui: VibeKeyTui,
  state: VibeKeyState,
  now: () => number = () => performance.now(),
): TuiInputListener {
  let lastWheelDir: -1 | 1 | 0 = 0;
  let lastWheelAt = Number.NEGATIVE_INFINITY;

  return (data: string): TuiInputListenerResult => {
    const menuActive = state.activeQuestions.size > 0 || isPickerComponent(tui.getFocusedComponent());

    const wheelDir = parseWheelDirection(data);
    if (wheelDir !== undefined) {
      if (menuActive) {
        const ts = now();
        if (wheelDir === lastWheelDir && ts - lastWheelAt < WHEEL_COOLDOWN_MS) {
          return { consume: true };
        }
        lastWheelDir = wheelDir;
        lastWheelAt = ts;
        // Inverted for macOS Natural Scrolling so clockwise moves down through options.
        return { data: wheelDir < 0 ? DOWN_ARROW : UP_ARROW };
      }
      lastWheelDir = 0;
      return undefined;
    }

    if (matchesKey(data, "ctrl+]")) {
      if (isKeyRelease(data) || isKeyRepeat(data)) {
        return { consume: true };
      }
      if (menuActive) {
        return { data: ENTER_KEY };
      }
      if (tui.isFollowingOutput === false && typeof tui.scrollToBottom === "function") {
        tui.scrollToBottom();
        return { consume: true };
      }
      if (!tui.isOverlayFocused?.()) {
        return { data: CYCLE_MODEL_KEY };
      }
      return { consume: true };
    }

    return undefined;
  };
}

export default function vibeKeyExtension(pi: ExtensionAPI): void {
  const state: VibeKeyState = {
    activeQuestions: new Set(),
  };

  const unsubscribeBlocked = pi.events.on("ask-user-question:blocked", (raw) => {
    const payload = raw as { active?: boolean; toolCallId?: string } | undefined;
    const id = payload?.toolCallId ?? "default";
    if (payload?.active) {
      state.activeQuestions.add(id);
    } else {
      state.activeQuestions.delete(id);
    }
  });

  let detachInput: (() => void) | undefined;

  const attach = (ctx: ExtensionContext): void => {
    state.activeQuestions.clear();
    if (!ctx.hasUI || ctx.mode !== "tui") return;

    ctx.ui.setWidget(
      "vibe-key",
      (tui: TUI) => {
        detachInput?.();
        detachInput = prependInputListener(
          tui as unknown as VibeKeyTui,
          createVibeKeyInputHandler(tui as unknown as VibeKeyTui, state),
        );
        return {
          render: () => [],
          invalidate: () => {},
          dispose: () => {
            detachInput?.();
            detachInput = undefined;
          },
        };
      },
      { placement: "belowEditor" },
    );
  };

  pi.on("session_start", (_event, ctx) => attach(ctx));
  pi.on("session_shutdown", () => {
    detachInput?.();
    detachInput = undefined;
    unsubscribeBlocked();
  });
}
