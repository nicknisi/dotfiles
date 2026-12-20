// Lantern Cursor: a cursor shader for Ghostty (1.4 or later).
// https://github.com/AlexArrufat/ghostty-lantern-cursor
// Version 1.1.2. Changes: CHANGELOG.md in the repository.
// SPDX-License-Identifier: MIT
//
// Install: copy this file into ~/.config/ghostty/shaders/, add
//   custom-shader = shaders/lantern-cursor.glsl
// to your Ghostty config, and reload it. To change something, edit the
// settings below and reload again.
//
// Cursor effects, all in the cursor's color:
// - Lantern: while you type, the text near the cursor takes its color, as if
//   the cursor were a lantern lighting the letters around it.
// - Rounded corners: the cursor gets softly rounded corners, also while it
//   moves; a thin bar or underline becomes a pill, and a hollow block (as in
//   an unfocused split) gets a rounded outline.
// - Slide: when the cursor moves, the real one is hidden for a moment and a copy
//   glides from the old position to the new one, showing the text it passes over
//   the way the real cursor does. When a program switches the cursor's shape
//   (block, bar, underline) or color, it morphs between them.
// - Trail: on jumps, a smear runs behind the gliding cursor and its tail catches
//   up, thinning as it goes, the way Neovide animates its cursor.
// - Glow: while you type, a soft halo breathes around the cursor.
// - Embers: while you type, small embers float up (or fall) from the cursor and fade, a
//   steady flow rather than a burst per keystroke. Jumps shed a stream of them
//   along their path.
// - Focus flash: when a split, window or quick terminal gains focus, a halo
//   swells around the cursor and fades, so you see at once where it is.
//
// Everything below draws in pixels with y growing down the screen and in sRGB
// colors, like the settings and Ghostty's color uniforms. mainImage at the very
// end converts what goes in and out where the screen differs (see Y_UP,
// LINEAR_BLENDING and DISPLAY_P3), so the drawing code is the same everywhere.

// ==== Settings ===============================================================

// Platform. This file is set for macOS's defaults and the Linux download for
// Linux's; nothing else differs between them.
const bool Y_UP = false;            // which way y grows in Ghostty's shaders: false on macOS,
                                    // true on Linux
const bool LINEAR_BLENDING = false; // match Ghostty's alpha-blending setting: false for native
                                    // (the macOS default), true for linear or linear-corrected
                                    // (the Linux default)
const bool DISPLAY_P3 = false;      // true on macOS, where Ghostty converts your colors to
                                    // Display P3 for the screen; false on Linux, or with
                                    // window-colorspace = display-p3

// Switches: set one to false to turn that effect off.
const bool SLIDE = true;         // motion: the cursor glides to its new position
const bool TRAIL = true;         // motion: a trail follows jumps
const bool GLOW = true;          // light: a halo breathes around the cursor while you type
const bool LANTERN = true;       // light: nearby text takes the cursor's color while you type
const bool EMBERS = true;        // light: embers float up from the cursor while you type
const bool FOCUS_FLASH = true;   // a halo flashes when the window or split gains focus
const bool NEWLINE_SMART = true; // on Enter, wait for the prompt, then glide to it with a
                                 // softer, longer trail; off: a plain jump
const bool SKIP_REDRAW = true;   // no animation into or out of the top-left corner, where
                                 // clear and full-screen programs send the cursor

// ---- Shape ------------------------------------------------------------------

const float CURSOR_ROUNDING = 0.2; // corner radius, in characters (0: square corners)

// ---- Motion -----------------------------------------------------------------

// Slide. While typing it moves at an even speed, so steady typing reads as one
// continuous motion; set the duration near the time between your keystrokes.
// On jumps it glides like over ice, slowing down gradually and skidding a little
// past its target before settling.
const float SLIDE_TYPING_DURATION = 0.1; // seconds to move one cell
const float SLIDE_JUMP_DURATION = 0.2;   // seconds to glide on longer jumps
const float SLIDE_SKID = 4.0;            // how far it slides past the target: 0 none, 4 about 5%,
                                         // 6 about 10%

// Trail. Keep TRAIL_DURATION a little longer than SLIDE_JUMP_DURATION, or the
// trail gets short.
const float TRAIL_DURATION = 0.25;     // seconds for the tail to reach the cursor
const float TRAIL_OPACITY = 0.85;      // opacity right behind the cursor
const float TRAIL_TAIL_WIDTH = 0.45;   // tail thickness as a fraction of the cursor's
const float TRAIL_TAIL_OPACITY = 0.35; // opacity at the tail, relative to the head

// New line: a downward jump that lands near the left edge is almost always a new
// prompt or line, as after Enter in a shell or REPL. Shells move the cursor
// several times on Enter (newline, output, prompt), so the cursor waits where it
// was for NEWLINE_HOLD; each move restarts the wait. Then it glides to where it
// settled, with a softer comet at least NEWLINE_TRAIL_LINES long.
const float NEWLINE_COLUMNS = 4.0;         // how close to the left edge it must land, in cells
const float NEWLINE_HOLD = 0.05;           // seconds; longer than the gaps between those moves
const float NEWLINE_TRAIL_DURATION = 0.35; // seconds for its tail to reach the cursor
const float NEWLINE_TRAIL_LINES = 3.0;     // minimum length of the softer comet, in lines
const float NEWLINE_TRAIL_OPACITY = 0.6;   // opacity of the softer comet behind the cursor

// Redraw: clearing or redrawing the screen sends the cursor to the top-left cell
// (clear, editors starting). Jumps into it and any move out of it are not
// animated. After a jump into it the cursor hides, while the shell still builds
// the prompt, then appears right at the prompt.
const float REDRAW_HOLD = 0.3; // seconds hidden after a jump into the corner

// ---- Light ------------------------------------------------------------------

// Envelope shared by glow, lantern and embers: on while you type, then hold and
// release (fade out) together once you stop.
const float LIGHT_HOLD = 0.15;    // seconds at full intensity after the last move
const float LIGHT_RELEASE = 0.25; // seconds to fade out after the hold

// Glow: the halo breathes on a steady clock of its own, so keystrokes do not
// restart it.
const float GLOW_INTENSITY = 0.65;    // at the cursor's edge, at the top of a breath (0..1)
const float GLOW_RADIUS = 0.8;        // how far the halo spreads at its widest, in characters
const float GLOW_BREATHE_RATE = 1.2;  // breaths per second
const float GLOW_BREATHE_MIN = 0.15;  // intensity at the dimmest point of a breath (0..1)

// Lantern: text near the cursor takes the cursor's color and stands further out
// from its background (lighter on dark themes, darker on light ones). It stays
// steady while the halo breathes. The light is a flat oval: wide along the line
// you are reading, short across lines, so the lines around it stay calm.
const float LANTERN_INTENSITY = 2.0; // how strongly text takes the cursor's color; above 1 the text
                                     // nearest the cursor takes it fully before the light fades
const float LANTERN_RANGE_X = 8.0;   // how far the light reaches left and right, in characters
const float LANTERN_RANGE_Y = 1.6;   // how far it reaches up and down, in lines (0: only the cursor's line)
const float LANTERN_FALLOFF = 3.0;   // falloff exponent: how fast it dims with distance (1: evenly;
                                     // 2: fast near the cursor, like a real light; higher: faster)
const float LANTERN_CONTRAST = 0.6;  // how much further lit text stands out from its background

// Embers: released on a steady clock while the light is on, not per keystroke,
// so typing never restarts them. Each one fades in, floats up, drifts, flickers
// slightly and fades out. Sizes vary, a few are clearly bigger, and some flare up
// for an instant.
const float EMBER_RATE = 14.0;           // embers per second, on average
const float EMBER_LIFETIME = 0.6;        // seconds each one lives
const float EMBER_INTENSITY = 0.8;       // at their brightest (0..1)
const float EMBER_SIZE = 0.15;           // radius, in characters
const float EMBER_BIG_CHANCE = 0.15;     // share of embers that are bigger (0..1)
const float EMBER_BIG_SIZE = 1.7;        // how much bigger those are
const float EMBER_SPARKLE_CHANCE = 0.25; // share of embers that flare up for an instant (0..1)
const float EMBER_RISE = 1.2;            // how far they float up, in lines
const bool EMBERS_FALL = false;          // true: they fall from the cursor's bottom instead, like
                                         // sparks from a welder
const float EMBER_DRIFT = 0.5;           // how far they drift sideways, in characters
const int EMBER_JUMP_COUNT = 12;         // extra embers shed along the path of each jump
const float EMBER_INERTIA = 0.3;         // on jumps, how far they fly on after the cursor, as a
                                         // share of the way it still had to go (0: they only rise)

// ---- Focus flash ------------------------------------------------------------

const float FOCUS_DURATION = 0.6;  // seconds until it has faded out
const float FOCUS_ATTACK = 0.08;   // seconds to swell to full strength
const float FOCUS_INTENSITY = 0.6; // at the cursor's edge, at its brightest (0..1)
const float FOCUS_RADIUS = 2.0;    // how far the halo spreads at its widest, in characters

// ==== End of settings: no need to edit below =================================

// Cell geometry.
// Moves up to TYPING_CELLS sideways count as typing; wide characters (CJK, emoji)
// move the cursor two cells per keystroke. CELL_ASPECT is a cell's width over its
// height, used when only a bar cursor's height is known.
const float TYPING_CELLS = 2.5;
const float CELL_ASPECT = 0.55;

// Internals.
const float HALO_REACH = 8.0; // beyond this many radii a halo is under 1/255
const float INV_PHI = 0.618034;
const float TAU = 6.2831853;
const float LIGHT_END = LIGHT_HOLD + LIGHT_RELEASE;  // the light is off after this
// The last ember is gone after this: released until the light is off, or along
// a jump until its glide ends.
const float EMBERS_END = max(LIGHT_END, SLIDE_JUMP_DURATION) + EMBER_LIFETIME;
const float LONGEST = max(max(TRAIL_DURATION, NEWLINE_TRAIL_DURATION),
                          max(SLIDE_JUMP_DURATION, EMBERS ? EMBERS_END : LIGHT_END))
    + max(NEWLINE_HOLD, REDRAW_HOLD); // nothing is drawn after this many seconds
const int EMBER_SLOTS = int(EMBER_LIFETIME * EMBER_RATE) + 2; // release times alive at once
// No ember reaches further from its center than this, in characters: three radii
// (where it is under 1/255) of the biggest ember while it flares.
const float EMBER_REACH = 3.0 * 1.5 * EMBER_SIZE * max(EMBER_BIG_SIZE, 1.1);

// --- Cursor geometry ---------------------------------------------------------

// Center of a cursor given as (bottom-left x, y, width, height).
vec2 cursorCenter(vec4 c) {
    return c.xy + vec2(c.z, -c.w) * 0.5;
}

// Size of a terminal cell, from the cursor's shape: a block is one cell, a bar is
// a cell tall but thin, an underline is a cell wide but short.
vec2 cellSize(vec4 c) {
    bool is_bar = c.z < c.w * 0.3;
    bool is_underline = c.w < c.z * 0.6;
    return vec2(is_bar ? c.w * CELL_ASPECT : c.z, is_underline ? c.z / CELL_ASPECT : c.w);
}

// Which way embers travel in y: up the screen, or down with EMBERS_FALL.
const float EMBER_DIR = EMBERS_FALL ? 1.0 : -1.0;

// --- Platform ----------------------------------------------------------------

// Where y grows upward (Y_UP), positions are flipped on the way in so that it
// grows down, and back when reading the screen.
vec2 fromPlatform(vec2 p) {
    return Y_UP ? vec2(p.x, iResolution.y - p.y) : p;
}

// A cursor uniform, (x, y, width, height), with y flipped the same way. Ghostty
// gives the corner with the larger y, which is the bottom-left with y down and
// the top-left with y up.
vec4 cursorRect(vec4 c) {
    return Y_UP ? vec4(c.x, iResolution.y - c.y + c.w, c.zw) : c;
}

// The color uniforms are sRGB, while the screen may hold linear light (with
// LINEAR_BLENDING) and Display P3 colors (with DISPLAY_P3). These convert what
// is read from the screen and what is written to it.
vec3 sRGBEncode(vec3 c) {
    c = max(c, 0.0);
    return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
}
vec3 sRGBDecode(vec3 c) {
    c = max(c, 0.0);
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}
// Between linear sRGB and linear Display P3 (same white point); columns.
const mat3 P3_TO_SRGB = mat3(1.2249, -0.0420, -0.0197, -0.2247, 1.0419, -0.0786, 0.0, 0.0, 1.0979);
const mat3 SRGB_TO_P3 = mat3(0.8225, 0.0332, 0.0171, 0.1774, 0.9669, 0.0724, 0.0, 0.0, 0.9108);

vec3 fromScreen(vec3 c) {
    if (!LINEAR_BLENDING && !DISPLAY_P3) return c;
    vec3 lin = LINEAR_BLENDING ? c : sRGBDecode(c);
    return sRGBEncode(DISPLAY_P3 ? P3_TO_SRGB * lin : lin);
}
vec3 toScreen(vec3 c) {
    if (!LINEAR_BLENDING && !DISPLAY_P3) return c;
    vec3 lin = sRGBDecode(c);
    if (DISPLAY_P3) lin = SRGB_TO_P3 * lin;
    return LINEAR_BLENDING ? max(lin, 0.0) : sRGBEncode(lin);
}

// The screen's color at a pixel position, in sRGB like the color uniforms.
vec3 screenAt(vec2 p) {
    return fromScreen(texture(iChannel0, fromPlatform(p) / iResolution.xy).rgb);
}

// --- Cells -------------------------------------------------------------------

// Top-left corner of the cell a cursor sits in: the grid of cells is laid out
// from it. Bars sit on the cell's left edge and underlines on its bottom, so it
// is measured from the cursor's bottom-left.
vec2 cellTopLeft(vec2 center, vec2 half_size, vec2 cell) {
    return vec2(center.x - half_size.x, center.y + half_size.y - cell.y);
}

// Center of the pixel just inside the top-left corner of a box with center c and
// half size h.
vec2 topLeftPixel(vec2 c, vec2 h) {
    return floor(c - h) + 0.5;
}

// Whether a cell is the top-left one. Window padding is unknown, and with
// window-padding-balance Ghostty adds up to half a cell to it, depending on the
// window's size. So allow up to one and a half cells of it.
bool atCorner(vec2 top_left, vec2 cell) {
    return all(lessThan(top_left, 1.5 * cell));
}

// --- Distance to the cursor's shape ------------------------------------------

// Signed distance from p to a box centered at the origin with half size h:
// negative inside. After Inigo Quilez's 2D distance functions.
float sdBox(vec2 p, vec2 h) {
    vec2 q = abs(p) - h;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}

// A box with corners rounded by r.
float sdRoundBox(vec2 p, vec2 h, float r) {
    return sdBox(p, h - r) - r;
}

// Corner radius of a cursor with half size h: CURSOR_ROUNDING, but at most half
// its thickness, so a thin bar or underline becomes a pill.
float cornerRadius(vec2 h, vec2 cell) {
    return min(CURSOR_ROUNDING * cell.x, min(h.x, h.y));
}

// --- Hollow outline ----------------------------------------------------------

// How much a color is the cursor's own (0..1).
float cursorColored(vec3 c, vec3 color) {
    return 1.0 - smoothstep(0.05, 0.2, distance(c, color));
}

// Thickness of a hollow cursor's outline, in pixels: how many pixels down from
// the middle of its top edge are in the cursor's color, at least 1. Glyphs almost
// never reach the top of a cell.
float outlineWidth(vec2 center, vec2 half_size, vec3 color) {
    vec2 top = vec2(floor(center.x) + 0.5, topLeftPixel(center, half_size).y);
    float width = 1.0;
    for (int k = 0; k < 6; k++) {
        if (cursorColored(screenAt(top + vec2(0.0, float(k))), color) < 0.5) break;
        width = float(k + 1);
    }
    return width;
}

// Whether a pixel lies on a hollow cursor's square outline, `ring` pixels thick.
bool onSquareOutline(vec2 p, vec2 center, vec2 half_size, float ring) {
    float dist = sdBox(p - center, half_size);
    return dist <= 0.0 && dist > -ring;
}

// How much of a pixel at distance `dist` from a rounded shape's edge its outline
// covers, `ring` pixels thick, antialiased.
float outlineCoverage(float dist, float ring) {
    return clamp(0.5 - dist, 0.0, 1.0) * clamp(0.5 + dist + ring, 0.0, 1.0);
}

// --- Glyph ink ---------------------------------------------------------------

// How much glyph ink a pixel of the real block cursor holds (0..1): the cursor
// draws text in iCursorText over `cursor`, its color as drawn there.
float inkOnCursor(vec3 c, vec3 cursor) {
    vec3 axis = iCursorText - cursor;
    float len2 = dot(axis, axis);
    return len2 < 1e-4 ? 0.0 : clamp(dot(c - cursor, axis) / len2, 0.0, 1.0);
}

// How much glyph ink an ordinary text pixel holds (0..1), by how far it is from
// the background.
float inkOnText(vec3 c, vec3 bg) {
    return smoothstep(0.08, 0.4, distance(c, bg));
}

float luma(vec3 c) {
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// The real cursor, where Ghostty draws it, and the cell it sits in, which
// stands for the grid of cells around it.
struct Cursor {
    vec2 center;
    vec2 half_size;
    vec2 cell_corner; // the cell's top-left corner
    vec2 cell;        // the cell's size
};

// Cells lined up with the cursor's: the top-left corner of its cell (.xy) and
// the cell size (.zw).
vec4 cursorGrid(Cursor c) {
    return vec4(c.cell_corner, c.cell);
}

// Background of the cell under a pixel, from its two top corners, which glyphs
// almost never reach (box drawing and tall letters reach the top middle). .a is
// how sure it is: 0 when the corners differ, as in powerline arrows. Cells are
// those of `grid` (see lineGrid), read a little in from their top in case it is
// a pixel off. On lines shorter than the font's the cursor reaches into the cell
// below it, covering those corners: they are read just below the cursor.
vec4 cellBackground(vec2 p, vec4 grid, Cursor c) {
    vec2 top_left = grid.xy + floor((p - grid.xy) / grid.zw) * grid.zw;
    float y = top_left.y + max(1.0, floor(0.1 * grid.w));
    if (abs(top_left.x + 0.5 * grid.z - c.center.x) < c.half_size.x
        && abs(y - c.center.y) < c.half_size.y) {
        y = c.center.y + c.half_size.y + 1.0;
    }
    vec3 left = screenAt(vec2(top_left.x + 1.0, y));
    vec3 right = screenAt(vec2(top_left.x + grid.z - 1.0, y));
    return vec4(left, 1.0 - smoothstep(0.02, 0.08, distance(left, right)));
}

// Background of the cursor's cell, which the cursor covers: its right neighbor's,
// else its left neighbor's, else the terminal's.
vec3 rowBackground(vec4 grid, Cursor c) {
    vec4 right = cellBackground(grid.xy + vec2(1.5, 0.5) * grid.zw, grid, c);
    if (right.a > 0.5) return right.rgb;
    vec4 left = cellBackground(grid.xy + vec2(-0.5, 0.5) * grid.zw, grid, c);
    return left.a > 0.5 ? left.rgb : iBackgroundColor;
}

// Background under a pixel, with how sure it is (.a). The cursor's own cell
// shows the cursor, so it takes the row's background.
vec4 pixelBackground(vec2 p, vec4 grid, Cursor c) {
    bool in_head = all(equal(floor((p - grid.xy) / grid.zw), vec2(0.0)));
    return in_head ? vec4(rowBackground(grid, c), 1.0) : cellBackground(p, grid, c);
}

// The color of a pixel row across a cell, from five points along it, with
// whether it is one color (.a): a row of background, which glyph strokes rarely
// fill from side to side (an 'm' has stems at the sides and the middle, with
// gaps between).
const float ROW_POINTS[4] = float[4](0.1, 0.3, 0.7, 0.9); // and 0.5

vec4 plainRow(float left, float width, float y) {
    vec3 c = screenAt(vec2(left + 0.5 * width, y));
    bool plain = true;
    for (int i = 0; i < 4; i++) {
        plain = plain && distance(screenAt(vec2(left + ROW_POINTS[i] * width, y)), c) < 0.03;
    }
    return vec4(c, float(plain));
}

// Where a line edge lies between pixel rows `from` and `to` in the cell at
// `left`: the row boundary where the background of `from`'s line meets that of
// `to`'s, the rows on either side of it each one color. A stroke between them,
// such as an underline, is neither. -1 if there is none.
//
// `from`'s background is `near` where it is known (.a = 1). Then the edge is
// looked for down the cell's left edge, which glyphs rarely reach, a pixel a
// row, and only where that changes from `near` to `to`'s color are the rows on
// either side read across the cell. Else `from`'s background is its first row
// of one color, which can be a stroke, and every row is read across.
float edgeIn(float left, float width, float from, float to, vec4 near) {
    float edge_x = floor(left) + 1.5;
    vec3 far_edge = screenAt(vec2(edge_x, to));
    vec3 from_edge = screenAt(vec2(edge_x, from));
    if (distance(from_edge, far_edge) < 0.05) return -1.0; // the lines look alike here
    float dir = sign(to - from);
    if (near.a > 0.5) {
        if (distance(near.rgb, far_edge) < 0.05) return -1.0;
        bool was_near = distance(from_edge, near.rgb) < 0.05;
        for (int i = 1; i < 128; i++) {
            float y = from + dir * float(i);
            if (dir * (y - to) > 0.0) break;
            vec3 edge = screenAt(vec2(edge_x, y));
            if (was_near && distance(edge, far_edge) < 0.05) {
                vec4 before = plainRow(left, width, y - dir);
                vec4 after = plainRow(left, width, y);
                if (before.a > 0.5 && after.a > 0.5 && distance(before.rgb, near.rgb) < 0.05
                    && distance(after.rgb, far_edge) < 0.05) return y - 0.5 * dir;
            }
            was_near = distance(edge, near.rgb) < 0.05;
        }
        return -1.0;
    }
    vec4 far = plainRow(left, width, to);
    if (far.a < 0.5) return -1.0;
    vec4 last = vec4(0.0);
    for (int i = 0; i < 128; i++) {
        float y = from + dir * float(i);
        if (dir * (y - to) > 0.0) break;
        vec4 row = plainRow(left, width, y);
        if (near.a < 0.5 && row.a > 0.5) {
            if (distance(row.rgb, far.rgb) < 0.05) return -1.0; // the lines look alike
            near = row;
        }
        if (row.a > 0.5 && last.a > 0.5 && distance(last.rgb, near.rgb) < 0.05
            && distance(row.rgb, far.rgb) < 0.05) return y - 0.5 * dir;
        last = row;
    }
    return -1.0;
}

// The cells as backgrounds are read from them: the top-left corner of the
// cursor's cell (.xy) and the cell size (.zw), as in cursorGrid but with the
// lines' own height. Ghostty keeps the cursor at the
// font's height, about centered on its line, also when adjust-cell-height makes
// lines shorter or taller, and shaders are not told the line height. So it is
// found on screen: on the cursor's line, in the cells nearest the cursor and
// nearest `light_x`, where the light is, the edges where the background changes
// to the line above's and below's. With only one of them the line is taken as
// centered on the cursor, which can be a pixel off. Where the lines around look
// alike there is no edge, and the cursor's height is used: reading their
// backgrounds a little off then makes no difference.
vec4 lineGrid(Cursor c, float light_x) {
    vec4 grid = cursorGrid(c);
    vec2 head_cell = c.cell_corner;
    vec2 cell = c.cell;
    if (abs(2.0 * c.half_size.y - cell.y) > 0.5) return grid; // an underline: no line height in it
    float top = floor(c.center.y - c.half_size.y + 0.5);
    float bottom = top + cell.y;
    float reach = ceil(0.3 * cell.y); // how far the line's edges may be from the cursor's
    float light_cell = head_cell.x + floor((light_x - head_cell.x) / cell.x) * cell.x;
    // The cursor's line's background, as seen right beside the cursor at its
    // middle row: where both sides agree, or else where one shows the terminal's
    // background (the other may be a wide glyph reaching out of its cell). In
    // cells with that background, a glyph's stroke across the cell is not taken
    // for it.
    vec3 right = screenAt(vec2(c.center.x + c.half_size.x + 0.5, c.center.y));
    vec3 left = screenAt(vec2(c.center.x - c.half_size.x - 0.5, c.center.y));
    vec4 near = vec4(right, float(distance(left, right) < 0.05));
    if (near.a < 0.5 && min(distance(left, iBackgroundColor), distance(right, iBackgroundColor)) < 0.05) {
        near = vec4(iBackgroundColor, 1.0);
    }
    float top_edge = -1.0;
    float bottom_edge = -1.0;
    for (int pass = 0; pass < 2; pass++) {
        float center = pass == 0 ? head_cell.x : light_cell;
        if (pass == 1 && abs(light_cell - head_cell.x) < 7.0 * cell.x) break; // searched already
        int last_ring = 6; // once one edge is found, the other is looked for one ring further
        for (int i = 0; i <= last_ring; i++) {
            for (int side = -1; side <= 1; side += 2) {
                float left = center + float(side * i) * cell.x;
                if ((i == 0 && side < 0) || abs(left - head_cell.x) < 0.5 * cell.x) continue;
                if (top_edge < 0.0) {
                    top_edge = edgeIn(left, cell.x, top + reach - 0.5, top - reach - 0.5, near);
                }
                if (bottom_edge < 0.0) {
                    bottom_edge = edgeIn(left, cell.x, bottom - reach + 0.5, bottom + reach + 0.5, near);
                }
            }
            if (top_edge >= 0.0 && bottom_edge >= 0.0) break;
            if ((top_edge >= 0.0 || bottom_edge >= 0.0) && last_ring == 6) last_ring = min(i + 1, 6);
        }
        if (top_edge >= 0.0 || bottom_edge >= 0.0) break;
    }
    if (top_edge >= 0.0 && bottom_edge >= 0.0) {
        grid.yw = vec2(top_edge, bottom_edge - top_edge);
    } else if (top_edge >= 0.0) {
        grid.yw = vec2(top_edge, cell.y - 2.0 * (top_edge - top));
    } else if (bottom_edge >= 0.0) {
        float line = cell.y - 2.0 * (bottom - bottom_edge);
        grid.yw = vec2(bottom_edge - line, line);
    }
    return grid.w > 0.5 * cell.y && grid.w < 2.0 * cell.y ? grid : cursorGrid(c);
}

// Background to paint where the real cursor is cleared away, at a pixel of it:
// what is right beside the cursor on that pixel row. That is right also where
// the cursor reaches into the lines above and below, which it does on lines
// shorter than the font's (adjust-cell-height). Where the two sides differ, a
// side whose color holds down to the cursor's middle row is trusted, else the
// background of the line the pixel is on.
vec3 clearedBackground(vec2 p, Cursor c) {
    float left_x = c.center.x - c.half_size.x - 0.5;
    float right_x = c.center.x + c.half_size.x + 0.5;
    vec3 left = screenAt(vec2(left_x, p.y));
    vec3 right = screenAt(vec2(right_x, p.y));
    if (distance(left, right) < 0.05) return right;
    if (distance(right, screenAt(vec2(right_x, c.center.y))) < 0.05) return right;
    if (distance(left, screenAt(vec2(left_x, c.center.y))) < 0.05) return left;
    vec4 grid = lineGrid(c, c.center.x);
    vec4 bg = pixelBackground(p, grid, c);
    return bg.a > 0.5 ? bg.rgb : rowBackground(grid, c);
}

// How opaque Ghostty draws the cursor (cursor-opacity): how far a corner pixel,
// which glyphs almost never reach, has gone from the background beside it toward
// the cursor's color. The top-left one first, then the others: on lines shorter
// than the font's, the corners lie in the lines above and below, where an
// underline may be under one. 1 where no corner is on the way from one color to
// the other, as at a password prompt's lock glyph, whose corners are empty.
float cursorOpacity(Cursor c, vec3 color) {
    vec2 top_left = topLeftPixel(c.center, c.half_size);
    vec2 span = 2.0 * (c.center - top_left);
    for (int i = 0; i < 4; i++) {
        vec2 corner = top_left + span * vec2(i & 1, i >> 1);
        vec3 bg = clearedBackground(corner, c);
        vec3 axis = color - bg;
        float len2 = dot(axis, axis);
        if (len2 < 0.01) continue;
        vec3 seen = screenAt(corner);
        float alpha = clamp(dot(seen - bg, axis) / len2, 0.0, 1.0);
        if (alpha > 0.1 && distance(seen, mix(bg, color, alpha)) < 0.05) return alpha;
    }
    return 1.0;
}

// The real cursor's color as drawn on the pixel row of p: `color` at opacity
// `alpha` over what is under it.
vec3 cursorSeen(vec2 p, Cursor c, vec3 color, float alpha) {
    return mix(clearedBackground(p, c), color, alpha);
}

// How much glyph ink a pixel holds (0..1), counting only what is surely ink:
// the background must be sure, and text is lighter than its background on dark
// themes and darker on light ones. A pixel the other way is background read
// wrongly, which would otherwise turn a whole cell into "text".
float textInk(vec3 c, vec4 bg) {
    float contrast = (luma(bg.rgb) < 0.5 ? 1.0 : -1.0) * (luma(c) - luma(bg.rgb));
    return inkOnText(c, bg.rgb) * bg.a * smoothstep(0.02, 0.1, contrast);
}

// Background under pixel p (of color `pixel`), for telling text from it. It is
// read from cells lined up with the cursor first, which is cheap and right on
// lines as tall as the cursor. On other lines it is still right where the
// cell's left edge, which glyphs rarely reach, shows that color both on the
// pixel's own row and a quarter of a cell further into the cell than it was
// read. And a pixel the color of both its cell's edges on its own row is that
// row's background (or a stroke across the cell, left unlit). Only text that is
// none of these, or in the cursor's own cell, has its line found on screen
// (near `light_x`), to be sure.
vec4 backgroundUnder(vec3 pixel, vec2 p, Cursor c, float light_x) {
    vec4 grid = cursorGrid(c);
    vec4 bg = pixelBackground(p, grid, c);
    if (textInk(pixel, bg) == 0.0) return bg;
    vec2 index = floor((p - grid.xy) / grid.zw);
    if (any(notEqual(index, vec2(0.0)))) {
        vec2 corner = grid.xy + index * grid.zw;
        float edge_x = floor(corner.x) + 1.5;
        vec3 edge = screenAt(vec2(edge_x, p.y));
        if (distance(edge, bg.rgb) < 0.05) {
            float quarter = floor(corner.y + 0.25 * grid.w) + 0.5;
            if (distance(screenAt(vec2(edge_x, quarter)), bg.rgb) < 0.05) return bg;
        } else if (distance(edge, pixel) < 0.05
                   && distance(screenAt(vec2(floor(corner.x + grid.z) - 1.5, p.y)), pixel) < 0.05) {
            return vec4(pixel, 1.0);
        }
    }
    vec4 lines = lineGrid(c, light_x);
    return any(notEqual(lines, grid)) ? pixelBackground(p, lines, c) : bg;
}

// --- Random numbers ----------------------------------------------------------

// Integer hash (lowbias32, by Chris Wellons): the same input always gives the same output, so an
// ember looks the same in every frame.
uint hash(uint x) {
    x ^= x >> 16; x *= 0x7feb352du;
    x ^= x >> 15; x *= 0x846ca68bu;
    x ^= x >> 16;
    return x;
}

// The n-th random number (0..1) of a seed.
float random(uint seed, uint n) {
    return float(hash(seed + n * 0x9e3779b9u) & 0xffffu) / 65535.0;
}

// --- Easing ------------------------------------------------------------------

// Fast at first, slowing to a stop at 1.
float easeOut(float x) {
    return 1.0 - (1.0 - x) * (1.0 - x);
}

// Constant friction, like a puck on ice: it slows down evenly, plus a bump near
// the end that carries it past the target and back. Ends at 1 with no speed left.
float easeIce(float x) {
    float y = 1.0 - x;
    return 1.0 - y * y + SLIDE_SKID * x * x * x * y * y;
}

// How far along its slide the cursor is t seconds after a move: 0 to 1, a bit
// past 1 during the skid of a jump.
float glideAt(float t, bool typing) {
    float p = t / (typing ? SLIDE_TYPING_DURATION : SLIDE_JUMP_DURATION);
    return p >= 1.0 ? 1.0 : (typing ? p : easeIce(p));
}

// The light envelope t seconds after a move: 1 during the hold, then fading to 0.
float lightEnvelope(float t) {
    return 1.0 - smoothstep(LIGHT_HOLD, LIGHT_END, t);
}

// --- The trail's swept shape -------------------------------------------------

// Distance from p to the rounded box at step t of a sweep from a to b, with half
// size ha to hb and corner radius ra to rb.
float sdSweepAt(vec2 p, vec2 a, vec2 b, vec2 ha, vec2 hb, float ra, float rb, float t) {
    return sdRoundBox(p - mix(a, b, t), mix(ha, hb, t), mix(ra, rb, t));
}

// Signed distance to the shape a rounded box sweeps while it moves from a to b
// and its half size and corner radius change from ha, ra to hb, rb. The distance
// is convex in the step, so a golden-section search finds the nearest box, one
// evaluation per iteration.
float sdSweep(vec2 p, vec2 a, vec2 b, vec2 ha, vec2 hb, float ra, float rb) {
    float lo = 0.0;
    float hi = 1.0;
    float m1 = 1.0 - INV_PHI;
    float m2 = INV_PHI;
    float d1 = sdSweepAt(p, a, b, ha, hb, ra, rb, m1);
    float d2 = sdSweepAt(p, a, b, ha, hb, ra, rb, m2);
    for (int i = 0; i < 16; i++) {
        if (d1 < d2) {
            hi = m2; m2 = m1; d2 = d1;
            m1 = hi - INV_PHI * (hi - lo);
            d1 = sdSweepAt(p, a, b, ha, hb, ra, rb, m1);
        } else {
            lo = m1; m1 = m2; d1 = d2;
            m2 = lo + INV_PHI * (hi - lo);
            d2 = sdSweepAt(p, a, b, ha, hb, ra, rb, m2);
        }
    }
    return min(d1, d2);
}

// --- Embers ------------------------------------------------------------------

// A pixel's color with one ember over it. The ember was released at `at`, is
// `age` (0..1) into its life, and `emit` says how strongly the light was on when
// it was released. On a jump it keeps some of the cursor's momentum: it flies on
// by `pull`, slowing down, so it trails behind the cursor like a spark shed in
// motion.
vec3 drawEmber(vec3 c, vec2 p, uint seed, float age, vec2 at, vec2 pull, float emit,
               vec2 cell, vec3 color) {
    // Its path: up from the top of the cursor (down from its bottom with
    // EMBERS_FALL), slowing down, drifting and swaying sideways.
    float ease = easeOut(age);
    float phase = random(seed, 4u);
    vec2 origin = at + vec2((random(seed, 1u) - 0.5) * cell.x, EMBER_DIR * 0.3 * cell.y);
    float rise = EMBER_RISE * cell.y * mix(0.5, 1.0, random(seed, 2u)) * ease;
    float sway = EMBER_DRIFT * cell.x * age
               * ((random(seed, 3u) - 0.5) * 2.0 + 0.3 * sin(TAU * (1.5 * age + phase)));
    vec2 off = p - (origin + pull * ease + vec2(sway, EMBER_DIR * rise));
    float reach = EMBER_REACH * cell.x;
    if (dot(off, off) > reach * reach) return c;

    // A soft dot that shrinks, fades in and out, and flickers a little. Sizes
    // vary a little, and a few are clearly bigger. Some flare up for an instant
    // at a random moment: brighter and a little bigger.
    float scale = random(seed, 5u) < EMBER_BIG_CHANCE ? EMBER_BIG_SIZE
                                                      : mix(0.8, 1.1, random(seed, 6u));
    float flare = random(seed, 7u) < EMBER_SPARKLE_CHANCE
                ? exp(-pow((age - mix(0.25, 0.6, random(seed, 8u))) / 0.06, 2.0)) : 0.0;
    float size = EMBER_SIZE * scale * (1.0 + 0.5 * flare) * cell.x * mix(1.0, 0.4, age);
    float dist2 = dot(off, off) / (size * size);
    if (dist2 > 9.0) return c;
    float life = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.4, 1.0, age));
    float flicker = 0.8 + 0.2 * sin(40.0 * age + TAU * phase);
    float brightness = mix(EMBER_INTENSITY * flicker, 1.0, flare);
    return mix(c, color, clamp(brightness * emit * life * exp(-dist2), 0.0, 1.0));
}

// --- Main --------------------------------------------------------------------

// Whether a pixel may need drawing at all, cheaply, so most pixels skip the rest.
// Nothing is drawn while the cursor is hidden, as full-screen programs hide it
// and move it around while they draw. Once the effects are over, only the
// cursor's own pixels are left to round.
bool mayDraw(vec2 p) {
    if (iCursorVisible == 0) return false;
    bool focusing = FOCUS_FLASH && iTime - iTimeFocus < FOCUS_DURATION;
    bool idle = (iTime - iTimeCursorChange >= LONGEST && !focusing) || iFocus == 0;
    if (!idle) return true;
    vec4 cur = cursorRect(iCurrentCursor);
    return CURSOR_ROUNDING > 0.0 && all(lessThanEqual(abs(p - cursorCenter(cur)), cur.zw * 0.5));
}

// Draws the effects over a pixel of the screen, at fragCoord (y down, sRGB).
void drawCursor(inout vec3 fragColor, in vec2 fragCoord) {
    vec4 cur = cursorRect(iCurrentCursor);
    vec4 prev = cursorRect(iPreviousCursor);
    float since_change = iTime - iTimeCursorChange;
    float focus_elapsed = iTime - iTimeFocus;
    bool focusing = FOCUS_FLASH && focus_elapsed < FOCUS_DURATION;
    vec2 half_size = cur.zw * 0.5;
    vec2 head = cursorCenter(cur);
    bool on_real = all(lessThanEqual(abs(fragCoord - head), half_size));
    vec2 cell = cellSize(cur);
    vec2 head_cell = cellTopLeft(head, half_size, cell);
    Cursor real = Cursor(head, half_size, head_cell, cell);
    vec3 color = iCurrentCursorColor.rgb;

    // An unfocused split or window gets no effects, since output there would set
    // them all off. Ghostty draws its cursor as a hollow block: clear that square
    // outline and draw a rounded one, as thick. At a password prompt it shows a
    // lock glyph instead, whose top-left corner is empty: that is left alone.
    if (iFocus == 0) {
        vec2 corner = topLeftPixel(head, half_size);
        float alpha = cursorOpacity(real, color);
        vec3 seen = cursorSeen(corner, real, color, alpha);
        if (cursorColored(screenAt(corner), seen) < 0.5) return;
        float ring = outlineWidth(head, half_size, seen);
        if (onSquareOutline(fragCoord, head, half_size, ring)) {
            fragColor = clearedBackground(fragCoord, real);
        }
        float dist = sdRoundBox(fragCoord - head, half_size, cornerRadius(half_size, cell));
        fragColor = mix(fragColor, color, alpha * outlineCoverage(dist, ring));
        return;
    }

    // Where the cursor was.
    vec2 from = cursorCenter(prev);
    vec2 from_half = prev.zw * 0.5;

    // What kind of change it was. A shape or color change in place counts as a
    // one-cell move: it gets the short duration.
    vec2 d = head - from;
    bool moved = dot(d, d) >= 1.0;
    bool reshaped = any(greaterThan(abs(prev.zw - cur.zw), vec2(0.5)));
    bool recolored = distance(iPreviousCursorColor.rgb, color) > 0.01;
    bool typing = abs(d.x) <= cell.x * TYPING_CELLS && abs(d.y) <= cell.y * 0.5;
    bool jump = moved && !typing;
    bool new_line = NEWLINE_SMART && jump && d.y > 0.0
        && head_cell.x < (NEWLINE_COLUMNS + 1.0) * cell.x;
    bool to_corner = atCorner(head_cell, cell);
    bool from_corner = atCorner(cellTopLeft(from, from_half, cell), cell);
    // Any move out of the corner counts, even a short one: a prompt like "❯ " is
    // only two cells from it, which would otherwise read as typing.
    bool redraw = SKIP_REDRAW && moved && (from_corner || (jump && to_corner));

    // Where a jump's trail starts: where the cursor came from, or for a new line's
    // softer comet at least NEWLINE_TRAIL_LINES back the way it came, its start
    // kept on screen. Jump embers are shed along it too.
    vec2 trail_from = from;
    float lines = length(d) / cell.y;
    if (new_line && lines < NEWLINE_TRAIL_LINES) {
        trail_from = head - d * (NEWLINE_TRAIL_LINES / lines);
        trail_from.x = max(trail_from.x, half_size.x);
    }

    // While the shell is still moving the cursor, wait, then go on as if the move
    // had just happened: on a new line, the cursor stays where it was; on a jump
    // into the corner, it hides. Leaving the corner shows it at once.
    bool line_wait = new_line && !from_corner;
    bool corner_wait = SKIP_REDRAW && jump && to_corner && !from_corner;
    float hold = corner_wait ? REDRAW_HOLD : NEWLINE_HOLD;
    bool hiding = corner_wait && since_change < hold;
    float wait = line_wait || corner_wait ? hold : 0.0;
    float elapsed = max(since_change - wait, 0.0);

    // Slide: where the gliding copy is now, morphing from the previous shape and
    // color. The morph is clamped: the skid past the target moves the copy but
    // must not overshoot its size or color.
    bool glides = SLIDE && !hiding && !redraw;
    bool sliding = glides && (moved || reshaped || recolored)
        && elapsed < (typing ? SLIDE_TYPING_DURATION : SLIDE_JUMP_DURATION);
    vec2 cursor = head;
    vec2 copy_half = half_size;
    vec3 copy_color = color;
    if (sliding) {
        float glide = glideAt(elapsed, typing);
        float morph = clamp(glide, 0.0, 1.0);
        cursor = mix(from, head, glide);
        copy_half = mix(from_half, half_size, morph);
        copy_color = mix(iPreviousCursorColor.rgb, color, morph);
    }

    // The copy: rounded, and for a hollow block just an outline as thick as the
    // one Ghostty draws. It is drawn while it slides, and a hollow one also at
    // rest, to round its outline.
    bool hollow = iCurrentCursorStyle == CURSORSTYLE_BLOCK_HOLLOW;
    float copy_radius = cornerRadius(copy_half, cell);
    float cursor_dist = sdRoundBox(fragCoord - cursor, copy_half, copy_radius);
    bool near_cursor = on_real || cursor_dist < 1.0;
    // How opaque the cursor is drawn, and so how the copy is drawn too.
    float alpha = near_cursor ? cursorOpacity(real, color) : 1.0;
    float ring = hollow && near_cursor
        ? outlineWidth(head, half_size, cursorSeen(topLeftPixel(head, half_size), real, color, alpha))
        : 0.0;
    bool block = !hollow && copy_half.x > copy_half.y * 0.3;
    bool redrawn = sliding || (hollow && CURSOR_ROUNDING > 0.0);

    // Hide the real cursor: redraw its cell as plain text on the row's background.
    // A block cursor shows text, so its glyph is read back from the cursor's colors;
    // a bar or underline is just removed, and a hollow block loses only its outline.
    // A block copy shows the text it covers, inverted like the real cursor.
    if ((redrawn || hiding) && near_cursor) {
        float ink = 0.0;
        if (hollow) {
            if (onSquareOutline(fragCoord, head, half_size, ring)) {
                fragColor = clearedBackground(fragCoord, real);
            }
        } else if (on_real) {
            vec3 bg = clearedBackground(fragCoord, real);
            ink = block ? inkOnCursor(fragColor, mix(bg, color, alpha)) : 0.0;
            fragColor = mix(bg, iForegroundColor, ink);
        } else if (block) {
            ink = textInk(fragColor, backgroundUnder(fragColor, fragCoord, real, cursor.x));
        }
        if (block) copy_color = mix(copy_color, iCursorText, ink);
    }
    if (hiding) return;

    // Round the real cursor's corners: outside the rounded shape, clear what is
    // in the cursor's color to the row's background, with an antialiased edge.
    // Anything else there is left alone: a glyph's ink, or the background around
    // the lock Ghostty shows at password prompts, which is a glyph, not a box.
    if (on_real && !redrawn && cursor_dist > -0.5) {
        vec3 bg = clearedBackground(fragCoord, real);
        fragColor = mix(fragColor, bg, cursorColored(fragColor, mix(bg, color, alpha))
                                       * clamp(0.5 + cursor_dist, 0.0, 1.0));
    }

    // Draw the copy, with antialiased edges. Otherwise leave the real cursor
    // untouched so the character under it stays readable.
    if (cursor_dist <= 0.0) {
        if (redrawn) {
            float fill = hollow ? outlineCoverage(cursor_dist, ring) : 1.0;
            fragColor = mix(fragColor, copy_color, alpha * fill);
        }
        return;
    }
    if (redrawn) {
        fragColor = mix(fragColor, copy_color, alpha * clamp(0.5 - cursor_dist, 0.0, 1.0));
    }

    // Lantern and glow, while the light envelope is on.
    float fade = lightEnvelope(elapsed);
    if (fade > 0.0) {
        // Lantern: text takes the cursor's color at its own brightness, pushed
        // further from its background. Its light is an oval: vertical distances
        // are scaled so that LANTERN_RANGE_Y lines reach as far as
        // LANTERN_RANGE_X characters. Background pixels hold no ink and are skipped.
        if (LANTERN) {
            float reach = LANTERN_RANGE_X * cell.x;
            vec2 scale = vec2(1.0, reach / (max(LANTERN_RANGE_Y, 1e-3) * cell.y));
            float dist = sdBox((fragCoord - cursor) * scale, copy_half * scale);
            float light = fade * min(1.0, LANTERN_INTENSITY
                        * pow(1.0 - clamp(dist / reach, 0.0, 1.0), LANTERN_FALLOFF));
            vec4 bg = vec4(0.0);
            float ink = 0.0;
            // Not on the copy's antialiased edge, whose mix with the copy's color
            // is no text; nor where it is too faint to see.
            if (light > 0.002 && cursor_dist >= 0.5) {
                bg = backgroundUnder(fragColor, fragCoord, real, cursor.x);
                ink = textInk(fragColor, bg);
            }
            if (ink > 0.0) {
                float text_luma = luma(fragColor);
                float target = clamp(text_luma + LANTERN_CONTRAST * (text_luma - luma(bg.rgb)),
                                     0.0, 1.0);
                vec3 lit = clamp(color * (target / max(luma(color), 1e-3)), 0.0, 1.0);
                fragColor = mix(fragColor, lit, light * ink);
            }
        }

        // Glow: brightest at the cursor's edge. It breathes with iTime, which
        // keeps running across keystrokes. fract() keeps the phase precise
        // however long Ghostty has been running.
        if (GLOW && cursor_dist < GLOW_RADIUS * cell.x * HALO_REACH) {
            float breath = 0.5 - 0.5 * cos(TAU * fract(GLOW_BREATHE_RATE * iTime));
            float strength = mix(GLOW_BREATHE_MIN, 1.0, breath);
            float radius = GLOW_RADIUS * cell.x * mix(0.6, 1.0, breath);
            fragColor = mix(fragColor, color,
                                GLOW_INTENSITY * exp(-cursor_dist / radius) * strength * fade);
        }
    }

    // Focus flash: swells in quickly, spreads outward and fades.
    if (focusing && cursor_dist < FOCUS_RADIUS * cell.x * HALO_REACH) {
        float t = focus_elapsed / FOCUS_DURATION;
        float strength = smoothstep(0.0, FOCUS_ATTACK, focus_elapsed) * (1.0 - smoothstep(0.0, 1.0, t));
        float radius = FOCUS_RADIUS * cell.x * mix(0.4, 1.0, easeOut(t));
        fragColor = mix(fragColor, color, FOCUS_INTENSITY * exp(-cursor_dist / radius) * strength);
    }

    // Embers. Only pixels in the area they can reach check them: around the
    // path, the skid past the target included, and above it as far as they rise.
    if (EMBERS && elapsed < EMBERS_END) {
        vec2 skid = abs(head - trail_from) * 0.025 * SLIDE_SKID; // covers easeIce's overshoot
        vec2 reach = vec2((1.3 * EMBER_DRIFT + EMBER_REACH + 0.5) * cell.x, cell.y) + skid;
        vec2 path_min = min(min(from, trail_from), head);
        vec2 path_max = max(max(from, trail_from), head);
        vec2 travel = vec2(0.0, (EMBER_RISE + 0.3) * cell.y); // how far they go up or down
        vec2 area_min = path_min - reach - (EMBER_DIR < 0.0 ? travel : vec2(0.0));
        vec2 area_max = path_max + reach + (EMBER_DIR > 0.0 ? travel : vec2(0.0));
        bool in_area = all(greaterThanEqual(fragCoord, area_min))
                    && all(lessThanEqual(fragCoord, area_max));
        bool ember_glide = glides && moved;
        bool ember_jump = ember_glide && jump;
        float glide_start = iTimeCursorChange + wait;
        bool early = (typing || line_wait) && moved && !redraw;

        // The steady flow: one may be released at every tick of a steady clock
        // (EMBER_RATE per second). Each tick's random numbers decide whether it
        // is, and its path. It starts where the cursor was at that moment: on the
        // slide once it started, or before that where the cursor was, which on a
        // new line includes its wait there. Earlier ticks count only while typing
        // or on a new line, where you were most likely typing just before; never
        // from a skipped redraw, where the cursor was not shown, as in the corner
        // after clear.
        float newest = floor(iTime * EMBER_RATE);
        for (int i = 0; in_area && i < EMBER_SLOTS; i++) {
            float tick = newest - float(i);
            float age = (iTime - tick / EMBER_RATE) / EMBER_LIFETIME;
            if (age >= 1.0) break;
            float t = tick / EMBER_RATE - glide_start;
            float emit = t >= 0.0 ? lightEnvelope(t) : (early ? 1.0 : 0.0);
            if (emit <= 0.0) continue;
            uint seed = hash(uint(tick));
            if (random(seed, 0u) > 0.7) continue; // an uneven flow
            vec2 at = t < 0.0 ? from : (ember_glide ? mix(from, head, glideAt(t, typing)) : head);
            vec2 pull = t >= 0.0 && ember_jump ? (head - at) * EMBER_INERTIA : vec2(0.0);
            fragColor = drawEmber(fragColor, fragCoord, seed, age, at, pull, emit,
                                      cell, color);
        }

        // A jump, a new line included, also sheds EMBER_JUMP_COUNT more along its
        // trail, from where the trail starts to the cursor, spread evenly over
        // the glide. Their randomness comes from the time of the jump, so every
        // jump looks different.
        uint jump_seed = ember_jump ? hash(floatBitsToUint(iTimeCursorChange)) : 0u;
        for (int k = 0; in_area && ember_jump && k < EMBER_JUMP_COUNT; k++) {
            float t = SLIDE_JUMP_DURATION * (float(k) + 0.5) / float(EMBER_JUMP_COUNT);
            float age = (elapsed - t) / EMBER_LIFETIME;
            if (age < 0.0) break; // later ones are not released yet
            if (age >= 1.0) continue;
            vec2 at = mix(trail_from, head, glideAt(t, false));
            fragColor = drawEmber(fragColor, fragCoord, hash(jump_seed + uint(k)), age,
                                      at, (head - at) * EMBER_INERTIA, 1.0, cell, color);
        }
    }

    // Trail: only on jumps, and not into or out of the corner.
    if (!TRAIL || !jump || redraw) return;
    float progress = elapsed / (new_line ? NEWLINE_TRAIL_DURATION : TRAIL_DURATION);
    if (progress >= 1.0) return;

    // The tail starts at the old position and follows the cursor, thinning as it
    // goes. It starts slowly and speeds up, so it lags well behind the gliding
    // cursor and catches up at the end; it never gets ahead of it.
    vec2 path = head - trail_from;
    float cursor_along = dot(cursor - trail_from, path) / dot(path, path);
    float e = min(smoothstep(0.0, 1.0, progress), cursor_along);
    vec2 tail = mix(trail_from, head, e);
    vec2 tail_half = max(half_size * mix(TRAIL_TAIL_WIDTH, 1.0, e), vec2(0.5));

    // Skip pixels outside the trail's bounding box before the costly distance search.
    vec2 box_min = min(tail - tail_half, cursor - copy_half) - 1.0;
    vec2 box_max = max(tail + tail_half, cursor + copy_half) + 1.0;
    if (any(lessThan(fragCoord, box_min)) || any(greaterThan(fragCoord, box_max))) return;

    float coverage = clamp(0.5 - sdSweep(fragCoord, tail, cursor, tail_half, copy_half,
                                         cornerRadius(tail_half, cell), copy_radius), 0.0, 1.0);
    if (coverage <= 0.0) return;

    // Brighter near the cursor, fainter toward the tail.
    vec2 seg = cursor - tail;
    float t = clamp(dot(fragCoord - tail, seg) / max(dot(seg, seg), 1e-4), 0.0, 1.0);
    float strength = new_line ? NEWLINE_TRAIL_OPACITY : TRAIL_OPACITY;
    fragColor = mix(fragColor, color, strength * mix(TRAIL_TAIL_OPACITY, 1.0, t) * coverage);
}

// Ghostty's entry point: one pixel of the screen. Pixels left alone are passed
// through untouched, without converting their color there and back.
void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    fragColor = texture(iChannel0, fragCoord / iResolution.xy);
    vec2 p = fromPlatform(fragCoord);
    if (!mayDraw(p)) return;
    vec3 before = fromScreen(fragColor.rgb);
    vec3 after = before;
    drawCursor(after, p);
    if (after != before) fragColor.rgb = toScreen(after);
}
