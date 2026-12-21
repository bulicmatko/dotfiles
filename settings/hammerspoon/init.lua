-- Keyboard mode for window sizes in Hammerspoon
-- Press Ctrl+Space, then one key: Space fills the screen, Cmd with an arrow
-- fills a half and keeps the mode open for the next key.
-- Esc (or Ctrl+Space again) cancels.
-- Edit the SETTINGS section and save: the config reloads automatically.

require("hs.ipc") -- lets the `hs` command-line tool talk to Hammerspoon
hs.window.animationDuration = 0

---------------------------------------------------------------- SETTINGS

local TRIGGER_MODS = { "ctrl" }
local TRIGGER_KEY  = "space"
local TIMEOUT      = 5 -- seconds before keyboard mode closes on its own

-- Sizes are in points. "Resize" keeps the window's current center point,
-- then nudges the window back on-screen if needed. "unit" is a share of the
-- screen: x, y, width, height from 0 to 1.
local ACTIONS = {
  { key = "c", label = "Center" },
  { key = "e", w = 1400, h = 800  },
  { key = "r", w = 1800, h = 1000 },
  { key = "t", w = 2500, h = 1300 },
  { key = "y", w = 3000, h = 1600 },
  { key = "g", w = 1200, h = 1400 },
  { key = "h", w = 600,  h = 1400 },
  { key = "d", w = 1679, h = 1860 },
  { mods = { "cmd" }, key = "left",  cap = "⌘←", label = "Left half",   unit = hs.geometry.rect(0,   0,   0.5, 1)   },
  { mods = { "cmd" }, key = "right", cap = "⌘→", label = "Right half",  unit = hs.geometry.rect(0.5, 0,   0.5, 1)   },
  { mods = { "cmd" }, key = "up",    cap = "⌘↑", label = "Top half",    unit = hs.geometry.rect(0,   0,   1,   0.5) },
  { mods = { "cmd" }, key = "down",  cap = "⌘↓", label = "Bottom half", unit = hs.geometry.rect(0,   0.5, 1,   0.5) },
  { key = "space", cap = "␣", label = "Full screen", unit = hs.geometry.rect(0, 0, 1, 1) },
}

-- Cheat sheet colors (follows macOS light/dark mode)
local THEMES = {
  dark = {
    bg      = { hex = "#1C1C1E", alpha = 0.97 },
    border  = { hex = "#FFFFFF", alpha = 0.10 },
    tile    = { hex = "#FFFFFF", alpha = 0.05 },
    keyFill = { hex = "#FFFFFF", alpha = 0.10 },
    keyLine = { hex = "#FFFFFF", alpha = 0.14 },
    keyText = { hex = "#FFFFFF" },
    text    = { hex = "#F2F2F7", alpha = 0.92 },
    muted   = { hex = "#FFFFFF", alpha = 0.40 },
    accent  = { hex = "#3B82F6" },
  },
  light = {
    bg      = { hex = "#FFFFFF", alpha = 0.98 },
    border  = { hex = "#000000", alpha = 0.10 },
    tile    = { hex = "#000000", alpha = 0.035 },
    keyFill = { hex = "#000000", alpha = 0.05 },
    keyLine = { hex = "#000000", alpha = 0.12 },
    keyText = { hex = "#1C1C1E" },
    text    = { hex = "#1C1C1E", alpha = 0.90 },
    muted   = { hex = "#000000", alpha = 0.40 },
    accent  = { hex = "#2F6FEB" },
  },
}

---------------------------------------------------------------- WINDOW ACTIONS

-- Keep a frame within the screen's usable area (excludes menu bar and Dock).
local function fitInside(f, s)
  f.w = math.min(f.w, s.w)
  f.h = math.min(f.h, s.h)
  f.x = math.max(s.x, math.min(f.x, s.x + s.w - f.w))
  f.y = math.max(s.y, math.min(f.y, s.y + s.h - f.h))
  return f
end

local function resizeFromCenter(w, h)
  return function(win)
    local f = win:frame()
    local cx, cy = f.x + f.w / 2, f.y + f.h / 2
    local target = hs.geometry.rect(cx - w / 2, cy - h / 2, w, h)
    win:setFrame(fitInside(target, win:screen():frame()))
  end
end

-- "Standard macOS center": centered horizontally, a quarter of the free
-- vertical space above the window (what NSWindow.center does).
local function macCenter(win)
  local f, s = win:frame(), win:screen():frame()
  f.x = s.x + (s.w - f.w) / 2
  f.y = s.y + math.max(0, (s.h - f.h) / 4)
  win:setFrame(fitInside(f, s))
end

---------------------------------------------------------------- CHEAT SHEET

local fonts     = hs.styledtext.defaultFonts or {}
local FONT      = fonts.system and fonts.system.name or "Helvetica Neue"
local FONT_BOLD = fonts.boldSystem and fonts.boldSystem.name or "Helvetica Neue Bold"

-- Panel layout: actions are laid out as a grid of square tiles.
local L = { pad = 12, tile = 100, gap = 8, key = 22, iconW = 48, iconH = 30,
            radius = 14, tileRadius = 9, footer = 24, margin = 16 }

-- A text element vertically centered in the box (x, y, w, h).
local function textEl(str, font, size, color, x, y, w, h, align)
  local sz = hs.drawing.getTextDrawingSize(str, { font = font, size = size })
  local th = sz and sz.h or size * 1.25
  return { type = "text", text = str, textFont = font, textSize = size,
           textColor = color, textAlignment = align or "left",
           frame = { x = x, y = y + (h - th) / 2, w = w, h = th } }
end

-- Mini screen icon showing the target size relative to the screen.
local function iconEls(a, x, y, screenFrame, C)
  local inset = 3
  local innerW, innerH = L.iconW - inset * 2, L.iconH - inset * 2
  local fw, fh, fx, fy
  if a.unit then
    fw, fh = innerW * a.unit.w, innerH * a.unit.h
    fx, fy = x + inset + innerW * a.unit.x, y + inset + innerH * a.unit.y
  elseif a.w then
    fw = math.max(3, innerW * math.min(1, a.w / screenFrame.w))
    fh = math.max(3, innerH * math.min(1, a.h / screenFrame.h))
    fy = y + inset + (innerH - fh) / 2
  else
    fw, fh = innerW * 0.45, innerH * 0.45
    fy = y + inset + (innerH - fh) / 4
  end
  fx = fx or x + inset + (innerW - fw) / 2
  return {
    { type = "rectangle", action = "stroke", strokeColor = C.muted, strokeWidth = 1.25,
      roundedRectRadii = { xRadius = 4, yRadius = 4 },
      frame = { x = x, y = y, w = L.iconW, h = L.iconH } },
    { type = "rectangle", action = "fill", fillColor = C.accent,
      roundedRectRadii = { xRadius = 2, yRadius = 2 },
      frame = { x = fx, y = fy, w = fw, h = fh } },
  }
end

local function buildHud(screen, themeName)
  local C  = THEMES[themeName or (hs.host.interfaceStyle() == "Dark" and "dark" or "light")]
  local sf = screen:frame()
  local M  = L.margin

  -- As close to a square grid as possible; the hint takes a spare cell if there is one.
  local n      = #ACTIONS
  local cols   = math.ceil(math.sqrt(n))
  local rows   = math.ceil(n / cols)
  local spare  = n < cols * rows
  local footer = spare and 0 or L.footer
  local W = L.pad * 2 + cols * L.tile + (cols - 1) * L.gap
  local H = L.pad * 2 + rows * L.tile + (rows - 1) * L.gap + footer

  local els = {
    { type = "rectangle", action = "strokeAndFill", fillColor = C.bg,
      strokeColor = C.border, strokeWidth = 1,
      roundedRectRadii = { xRadius = L.radius, yRadius = L.radius },
      frame = { x = M, y = M, w = W, h = H },
      withShadow = true,
      shadow = { blurRadius = 6, color = { hex = "#000000", alpha = 0.22 }, offset = { h = 2, w = 0 } } },
  }
  local function add(e) table.insert(els, e) end
  local function cell(i) -- top-left corner of the i-th tile (1-based)
    local col, row = (i - 1) % cols, (i - 1) // cols
    return M + L.pad + col * (L.tile + L.gap), M + L.pad + row * (L.tile + L.gap)
  end

  for i, a in ipairs(ACTIONS) do
    local tx, ty = cell(i)

    add({ type = "rectangle", action = "fill", fillColor = C.tile,
          roundedRectRadii = { xRadius = L.tileRadius, yRadius = L.tileRadius },
          frame = { x = tx, y = ty, w = L.tile, h = L.tile } })

    local kx, ky = tx + 8, ty + 8
    local kw = a.cap and 36 or L.key
    add({ type = "rectangle", action = "strokeAndFill", fillColor = C.keyFill,
          strokeColor = C.keyLine, strokeWidth = 1,
          roundedRectRadii = { xRadius = 5, yRadius = 5 },
          frame = { x = kx, y = ky, w = kw, h = L.key } })
    add(textEl(a.cap or a.key:upper(), FONT_BOLD, 12, C.keyText, kx, ky, kw, L.key, "center"))

    for _, e in ipairs(iconEls(a, tx + (L.tile - L.iconW) / 2, ty + 36, sf, C)) do add(e) end

    add(textEl(a.label or string.format("%d × %d", a.w, a.h), FONT, 12, C.text,
               tx, ty + 70, L.tile, 22, "center"))
  end

  if spare then
    local tx, ty = cell(n + 1)
    add(textEl("esc to cancel", FONT, 11, C.muted, tx, ty, L.tile, L.tile, "center"))
  else
    add(textEl("esc to cancel", FONT, 11, C.muted, M, M + H - L.pad - footer, W, footer, "center"))
  end

  -- Apple-style center (same as the C action): a quarter of the free space above.
  local c = hs.canvas.new({ x = sf.x + (sf.w - W) / 2 - M, y = sf.y + math.max(0, (sf.h - H) / 4) - M,
                            w = W + 2 * M, h = H + 2 * M })
  c:level(hs.canvas.windowLevels.overlay)
  c:behaviorAsLabels({ "canJoinAllSpaces", "transient" })
  c:appendElements(els)
  return c
end

---------------------------------------------------------------- KEYBOARD MODE

local mode = hs.hotkey.modal.new(TRIGGER_MODS, TRIGGER_KEY)
local hud, timer

function mode:entered()
  local win = hs.window.focusedWindow()
  hud = buildHud(win and win:screen() or hs.screen.mainScreen())
  hud:show(0.08)
  timer = hs.timer.doAfter(TIMEOUT, function() mode:exit() end)
end

function mode:exited()
  if hud then hud:delete(0.12); hud = nil end
  if timer then timer:stop(); timer = nil end
end

for _, a in ipairs(ACTIONS) do
  local fn = a.unit and function(win) win:moveToUnit(a.unit) end
    or a.w and resizeFromCenter(a.w, a.h) or macCenter
  mode:bind(a.mods or {}, a.key, function()
    local win = hs.window.focusedWindow()
    -- Cmd keys keep the mode open and restart its timeout.
    if a.mods then timer:setNextTrigger(TIMEOUT) else mode:exit() end
    if win then fn(win) end
  end)
end

mode:bind({}, "escape", function() mode:exit() end)
mode:bind(TRIGGER_MODS, TRIGGER_KEY, function() mode:exit() end)

---------------------------------------------------------------- AUTO-RELOAD

-- ~/.hammerspoon/init.lua links to the dotfiles checkout, and saving edits
-- the linked file, so watch the folder that holds it.
local configDir = hs.fs.pathToAbsolute(hs.configdir .. "/init.lua"):match("^(.*)/")

-- Global so it isn't garbage-collected; also handy for debugging in the console.
WindowKeys = {
  mode = mode,
  buildHud = buildHud,
  watcher = hs.pathwatcher.new(configDir, function(files)
    for _, f in ipairs(files) do
      if f:sub(-4) == ".lua" then hs.reload() return end
    end
  end):start(),
}

hs.alert.show("Hammerspoon config loaded", { textSize = 14, radius = 10, strokeWidth = 0 }, 1)
