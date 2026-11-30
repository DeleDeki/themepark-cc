-- Ride controller for CC:Tweaked. Save as startup.lua.
-- Screens: CC monitors and Tom's Peripherals GPUs, attached directly or over wired modems.

local RIDE_NAME      = "The Ranger"
local SHOW_RIDE_NAME = true
local MODE           = "auto"   -- "auto": loop forever, "button": one cycle per press

local RIDE_SIDE   = "back"      -- clutch output
local DOOR_SIDE   = "left"      -- door output
local BUTTON_SIDE = "right"     -- start input (button mode)

local DOOR_OPEN      = 15       -- door output while boarding
local DOOR_CLOSED    = 0        -- door output while operating
local STOP_POWER     = 0      -- ride output while idle or stopped
local TOUCH_TO_START = false     -- touching a screen starts the ride (button mode)

-- time: seconds | power: 0-15 on RIDE_SIDE | status: "boarding" or "operating"
-- extra (optional): more outputs for the step, e.g. extra = { right = 15 }
local STEPS = {
 
  { time = 45, power = 0, status = "boarding"  },
  { time = 0.25,  power = 15, status = "operating" }, 
  { time = 13, power = 0,  status = "operating" }, 
  { time = 0.5,  power = 15, status = "operating" }, 
  { time = 11,  power = 0, status = "operating" },
  { time = 1,  power = 15, status = "operating" },
  { time = 12,  power = 0, status = "operating" },
  { time = 2,  power = 15, status = "operating" },
  { time = 12,  power = 0, status = "operating" },
  { time = 3,  power = 15, status = "operating" },
  { time = 15,  power = 0, status = "operating" },
}

local TEXT = {
  board     = "BOARD NOW",
  countdown = "Departs in %ds",
  waiting   = "Waiting to start",
  operating = "RIDE OPERATING",
  stayAway  = "Please step away",
  closed    = "RIDE CLOSED",
}

-- 0xRRGGBB (GPU screens and advanced monitors). accent: ride name, bar, stripes, blink
local COLORS = {
  boarding  = { bg = 0x0B6E35, text = 0xFFFFFF, accent = 0xFFD447 },
  operating = { bg = 0x9E1A1A, text = 0xFFFFFF, accent = 0xFFC400 },
  closed    = { bg = 0x2B2B2B, text = 0xDDDDDD, accent = 0x888888 },
}

local GPU_RESOLUTION = 32       -- pixels per monitor block, 16-64
local FONT           = "ascii"  -- "ascii", "unicode_page_00" (thin), "ascii_sga" (enchanting table)

local ANIMATE        = true     -- master switch for animations
local FPS            = 5        -- screen updates per second while animating
local HAZARD_STRIPES = true     -- scrolling stripes while operating (GPU only)
local BLINK_TITLE    = true     -- title flashes while operating
local PROGRESS_BAR   = true     -- countdown bar while boarding

------------------------------------------------------------------

local SIDES = { top = true, bottom = true, left = true, right = true, front = true, back = true }
local FONT_HEIGHT = (FONT == "ascii" or FONT == "ascii_sga") and 8 or 16
local STRIPE_DARK = 0x111111

local extraSides, displays = {}, {}
local boardTotal, prevStatus, lastTerm = 1, nil, nil

local function fail(msg) error(msg, 0) end

local function checkSide(name, side)
  if not SIDES[side] then fail(name .. ": invalid side '" .. tostring(side) .. "'") end
end

local function checkPower(name, p)
  if type(p) ~= "number" or p < 0 or p > 15 or p % 1 ~= 0 then
    fail(name .. ": must be a whole number 0-15 (got " .. tostring(p) .. ")")
  end
end

local function validate()
  if MODE ~= "auto" and MODE ~= "button" then fail('MODE: must be "auto" or "button"') end
  checkSide("RIDE_SIDE", RIDE_SIDE)
  checkSide("DOOR_SIDE", DOOR_SIDE)
  local used = { [RIDE_SIDE] = "RIDE_SIDE" }
  if used[DOOR_SIDE] then fail("DOOR_SIDE: already used by RIDE_SIDE") end
  used[DOOR_SIDE] = "DOOR_SIDE"
  if MODE == "button" then
    checkSide("BUTTON_SIDE", BUTTON_SIDE)
    if used[BUTTON_SIDE] then fail("BUTTON_SIDE: already used by " .. used[BUTTON_SIDE]) end
    used[BUTTON_SIDE] = "BUTTON_SIDE"
  end
  checkPower("DOOR_OPEN", DOOR_OPEN)
  checkPower("DOOR_CLOSED", DOOR_CLOSED)
  checkPower("STOP_POWER", STOP_POWER)
  if type(FPS) ~= "number" or FPS <= 0 then fail("FPS: must be more than 0") end
  if type(GPU_RESOLUTION) ~= "number" or GPU_RESOLUTION < 16 or GPU_RESOLUTION > 64 then
    fail("GPU_RESOLUTION: must be 16-64")
  end
  for _, st in ipairs({ "boarding", "operating", "closed" }) do
    local c = COLORS[st]
    if type(c) ~= "table" or type(c.bg) ~= "number" or type(c.text) ~= "number" or type(c.accent) ~= "number" then
      fail("COLORS." .. st .. ": needs bg, text and accent")
    end
  end
  if #STEPS == 0 then fail("STEPS: needs at least one step") end
  for i, s in ipairs(STEPS) do
    local at = "Step " .. i
    if type(s.time) ~= "number" or s.time <= 0 then fail(at .. ": time must be more than 0") end
    checkPower(at .. " power", s.power)
    if s.status ~= "boarding" and s.status ~= "operating" then
      fail(at .. ': status must be "boarding" or "operating"')
    end
    for side, p in pairs(s.extra or {}) do
      checkSide(at .. " extra", side)
      if used[side] then fail(at .. " extra: " .. side .. " already used by " .. used[side]) end
      checkPower(at .. " extra " .. side, p)
      extraSides[side] = true
    end
  end
end

local function setOutputs(power, doorsOpen, extra)
  redstone.setAnalogOutput(DOOR_SIDE, doorsOpen and DOOR_OPEN or DOOR_CLOSED)
  redstone.setAnalogOutput(RIDE_SIDE, power)
  for side in pairs(extraSides) do
    redstone.setAnalogOutput(side, extra and extra[side] or 0)
  end
end

-- Screen content ---------------------------------------------------

local function wrapWords(text, maxW, measure)
  local out, line = {}, ""
  for word in text:gmatch("%S+") do
    local joined = line == "" and word or line .. " " .. word
    if line ~= "" and measure(joined) > maxW then
      out[#out + 1] = line
      line = word
    else
      line = joined
    end
  end
  if line ~= "" then out[#out + 1] = line end
  return out
end

local function shade(c, k)
  local r, g, b = math.floor(c / 65536) % 256, math.floor(c / 256) % 256, c % 256
  return math.floor(r * k) * 65536 + math.floor(g * k) * 256 + math.floor(b * k)
end

local function buildFrame(status, secondsLeft, barFrac)
  local c, t = COLORS[status], os.clock()
  local f = { bg = c.bg, text = c.text, accent = c.accent, titleColor = c.text }
  if status == "boarding" then
    f.title = TEXT.board
    if secondsLeft then
      f.sub = string.format(TEXT.countdown, secondsLeft)
      f.subTemplate = string.format(TEXT.countdown, tonumber(string.rep("8", #tostring(secondsLeft))))
      if PROGRESS_BAR then f.bar = math.max(0, math.min(1, barFrac or 0)) end
    else
      f.sub = TEXT.waiting
    end
  elseif status == "operating" then
    f.title, f.sub = TEXT.operating, TEXT.stayAway
    if ANIMATE and BLINK_TITLE and math.floor(t * 2) % 2 == 1 then f.titleColor = c.accent end
    if ANIMATE and HAZARD_STRIPES then f.phase = math.floor(t * FPS) end
  else
    f.title, f.sub = TEXT.closed, ""
  end
  f.subTemplate = f.subTemplate or f.sub
  return f
end

local function textItems(f, template)
  local items = {}
  if SHOW_RIDE_NAME and RIDE_NAME ~= "" then
    items[#items + 1] = { key = "name", text = RIDE_NAME, ratio = 0.7, color = f.accent }
  end
  items[#items + 1] = { key = "title", text = f.title, ratio = 1, color = f.titleColor }
  local sub = template and f.subTemplate or f.sub
  if sub ~= "" then items[#items + 1] = { key = "sub", text = sub, ratio = 0.5, color = f.text } end
  return items
end

-- Tom's Peripherals GPU -------------------------------------------

local function gpuRows(g, items, availW)
  local rows, total, biggest = {}, 0, 1
  for _, it in ipairs(items) do biggest = math.max(biggest, it.size) end
  local gap = math.max(2, math.floor(FONT_HEIGHT * biggest / 4))
  for k, it in ipairs(items) do
    local lines = wrapWords(it.text, availW, function(t) return g.getTextLength(t, it.size, 1) end)
    for n, line in ipairs(lines) do
      rows[#rows + 1] = { text = line, size = it.size, color = it.color, y = total,
                          w = g.getTextLength(line, it.size, 1) }
      total = total + FONT_HEIGHT * it.size + (n < #lines and it.size or 0)
    end
    if k < #items then total = total + gap end
  end
  return rows, total
end

-- Biggest text that fits; drops the ride name, then the subtitle, if space runs out
local function pickLayout(g, items, availW, availH)
  local dropOrder = { "name", "sub" }
  for dropCount = 0, #dropOrder do
    local list = {}
    for _, it in ipairs(items) do
      local keep = true
      for n = 1, dropCount do
        if dropOrder[n] == it.key then keep = false end
      end
      if keep then list[#list + 1] = it end
    end
    local function widthFit(it) return math.floor(availW / math.max(1, g.getTextLength(it.text, 1, 1))) end
    local maxTitle = 1
    for _, it in ipairs(list) do
      if it.key == "title" then maxTitle = math.max(1, math.min(math.floor(availH / FONT_HEIGHT), widthFit(it))) end
    end
    for titleSize = maxTitle, 1, -1 do
      for _, it in ipairs(list) do
        it.size = math.max(1, math.min(math.floor(titleSize * it.ratio + 0.5), widthFit(it)))
      end
      local rows, total = gpuRows(g, list, availW)
      local fits = total <= availH
      for _, r in ipairs(rows) do
        if r.w > availW then fits = false end
      end
      if fits then
        local layout = {}
        for _, it in ipairs(list) do layout[it.key] = it.size end
        return layout
      end
    end
  end
  return { title = 1 }
end

local function stripes(g, y0, W, h, phase, color)
  g.filledRectangle(1, y0, W, h, STRIPE_DARK)
  local sw = math.max(2, h)
  local shift = phase * math.max(1, math.floor(sw / 2))
  for row = 0, h - 1 do
    local x = 1 - (shift + row) % (sw * 2)
    while x <= W do
      local x1, x2 = math.max(1, x), math.min(W, x + sw - 1)
      if x2 >= x1 then g.filledRectangle(x1, y0 + row, x2 - x1 + 1, 1, color) end
      x = x + sw * 2
    end
  end
end

local function drawGpu(d, f)
  local g = d.gpu
  local W, H = g.getSize()
  if not W or W < 8 or H < 8 then return end
  local band = math.max(2, math.floor(H / 10))
  local topBand = f.phase and band or 0
  local bottomBand = (f.phase or f.bar) and band or 0

  local layoutKey = table.concat({ W, H, topBand, bottomBand, f.title, f.subTemplate }, "|")
  if d.layoutKey ~= layoutKey then
    d.margin = math.max(1, math.floor(W / 24))
    d.availW = W - d.margin * 2
    d.layout = pickLayout(g, textItems(f, true), d.availW, H - topBand - bottomBand - 2)
    d.layoutKey = layoutKey
  end

  local barPx = f.bar and math.floor(W * f.bar + 0.5)
  local frameKey = table.concat({ layoutKey, f.sub, f.titleColor, f.bg, tostring(f.phase), tostring(barPx) }, "|")
  if d.frameKey == frameKey then return end
  d.frameKey = frameKey

  g.fill(f.bg)
  if f.phase then
    stripes(g, 1, W, band, f.phase, f.accent)
    stripes(g, H - band + 1, W, band, f.phase, f.accent)
  elseif f.bar then
    g.filledRectangle(1, H - band + 1, W, band, shade(f.bg, 0.55))
    if barPx > 0 then g.filledRectangle(1, H - band + 1, barPx, band, f.accent) end
  end

  local items = {}
  for _, it in ipairs(textItems(f)) do
    it.size = d.layout[it.key]
    if it.size then items[#items + 1] = it end
  end
  local rows, total = gpuRows(g, items, d.availW)
  local y0 = topBand + math.floor((H - topBand - bottomBand - total) / 2) + 1
  for _, r in ipairs(rows) do
    local x = d.margin + math.floor((d.availW - r.w + r.size) / 2) + 1
    x = math.max(1, math.min(x, W - r.w + 1))
    pcall(g.drawText, x, y0 + r.y, r.text, r.color, -1, r.size, 1)
  end
  g.sync()
end

-- CC monitors -------------------------------------------------------

local function fitScale(m)
  local texts = { TEXT.board, TEXT.waiting, TEXT.operating, TEXT.stayAway, TEXT.closed,
                  string.format(TEXT.countdown, 999) }
  if SHOW_RIDE_NAME then texts[#texts + 1] = RIDE_NAME end
  local need = 0
  for _, t in ipairs(texts) do need = math.max(need, #t) end
  for scale = 5, 0.5, -0.5 do
    m.setTextScale(scale)
    local w, h = m.getSize()
    if w >= need + 2 and h >= 5 then return end
  end
end

local function drawMon(d, f)
  local m = d.mon
  local w, h = m.getSize()
  local cells = f.bar and math.floor(w * f.bar + 0.5)
  local key = table.concat({ w, h, f.title, f.sub, f.titleColor, f.bg, tostring(cells) }, "|")
  if d.frameKey == key then return end
  d.frameKey = key

  local colour = m.isColor()
  if colour then
    m.setPaletteColor(colors.black, f.bg)
    m.setPaletteColor(colors.white, f.text)
    m.setPaletteColor(colors.yellow, f.accent)
  end
  local function slot(c) return (colour and c == f.accent and c ~= f.text) and colors.yellow or colors.white end

  local lines = {}
  for k, it in ipairs(textItems(f)) do
    for _, l in ipairs(wrapWords(it.text, w, string.len)) do
      lines[#lines + 1] = { text = l, color = slot(it.color) }
    end
    if k == 1 and SHOW_RIDE_NAME then lines[#lines + 1] = { text = "" } end
  end
  local barRows = cells and 1 or 0
  if #lines + barRows > h then
    for i = #lines, 1, -1 do
      if lines[i].text == "" then table.remove(lines, i) end
    end
  end

  m.setBackgroundColor(colors.black)
  m.clear()
  local top = math.floor((h - barRows - #lines) / 2) + 1
  for i, l in ipairs(lines) do
    m.setTextColor(l.color)
    m.setCursorPos(math.floor((w - #l.text) / 2) + 1, top + i - 1)
    m.write(l.text)
  end
  if cells and cells > 0 then
    m.setCursorPos(1, h)
    m.setBackgroundColor(colour and colors.yellow or colors.white)
    m.write(string.rep(" ", cells))
  end
end

-- Displays ------------------------------------------------------------

local function scanDisplays()
  displays = {}
  for _, name in ipairs(peripheral.getNames()) do
    local p = peripheral.wrap(name)
    if peripheral.hasType(name, "tm_gpu") then
      pcall(p.setSize, GPU_RESOLUTION)
      pcall(p.setFont, FONT)
      pcall(p.refreshSize)
      displays[#displays + 1] = { gpu = p }
    elseif peripheral.hasType(name, "monitor") then
      pcall(fitScale, p)
      displays[#displays + 1] = { mon = p }
    end
  end
end

local function render(status, secondsLeft, barFrac)
  local f = buildFrame(status, secondsLeft, barFrac)
  for _, d in ipairs(displays) do
    pcall(d.gpu and drawGpu or drawMon, d, f)
  end
end

local function drawTerminal(line1, line2)
  local key = line1 .. "\n" .. line2
  if key == lastTerm then return end
  lastTerm = key
  term.setBackgroundColor(colors.black)
  term.setTextColor(colors.white)
  term.clear()
  term.setCursorPos(1, 1)
  print(RIDE_NAME .. " [" .. MODE .. "]")
  print(line1)
  print(line2)
  print("")
  print("Ctrl+T to stop")
end

-- Sequencing ----------------------------------------------------------

local function handleEvent(ev)
  if ev == "peripheral" or ev == "peripheral_detach" or ev == "monitor_resize" then scanDisplays() end
end

local function waitFor(seconds, draw, onEvent)
  local finish = seconds and os.clock() + seconds
  while true do
    local left = finish and finish - os.clock()
    if left and left <= 0.01 then return end
    draw(left)
    local delay = ANIMATE and 1 / FPS or 1
    if left then delay = math.min(delay, left) end
    local timer = os.startTimer(delay)
    while true do
      local ev, a, b, c = os.pullEvent()
      if ev == "timer" and a == timer then break end
      if onEvent and onEvent(ev, a, b, c) then return end
      handleEvent(ev)
    end
  end
end

local function boardingRemaining(i, left, looping)
  local total, n, j = left, #STEPS, i
  for _ = 1, n - 1 do
    j = j + 1
    if j > n then
      if not looping then break end
      j = 1
    end
    if STEPS[j].status ~= "boarding" then break end
    total = total + STEPS[j].time
  end
  return total
end

local function runStep(i, looping)
  local s = STEPS[i]
  setOutputs(s.power, s.status == "boarding", s.extra)
  for _, d in ipairs(displays) do
    if d.gpu then pcall(d.gpu.refreshSize) end
  end
  if s.status == "boarding" and prevStatus ~= "boarding" then
    boardTotal = boardingRemaining(i, s.time, looping)
  end
  prevStatus = s.status

  waitFor(s.time, function(left)
    if s.status == "boarding" then
      local remaining = boardingRemaining(i, left, looping)
      render("boarding", math.ceil(remaining - 0.01), remaining / boardTotal)
    else
      render("operating")
    end
    drawTerminal(string.format("Step %d/%d  %s  power %d", i, #STEPS, s.status, s.power),
                 string.format("%ds left", math.ceil(left - 0.01)))
  end)
end

local function waitForStart()
  setOutputs(STOP_POWER, true)
  prevStatus = nil
  local wasOn = redstone.getInput(BUTTON_SIDE)
  waitFor(nil, function()
    render("boarding")
    drawTerminal("Waiting for start (" .. BUTTON_SIDE .. ")", "")
  end, function(ev)
    if ev == "redstone" then
      local on = redstone.getInput(BUTTON_SIDE)
      local pressed = on and not wasOn
      wasOn = on
      return pressed
    end
    return TOUCH_TO_START and (ev == "monitor_touch" or ev == "tm_monitor_touch")
  end)
end

local function main()
  validate()
  scanDisplays()
  while true do
    if MODE == "button" then waitForStart() end
    for i = 1, #STEPS do runStep(i, MODE == "auto") end
  end
end

while true do
  local _, err = pcall(main)
  pcall(setOutputs, STOP_POWER, false)
  pcall(scanDisplays)
  pcall(render, "closed")
  if err == "Terminated" then
    term.clear()
    term.setCursorPos(1, 1)
    print("Ride controller stopped. Type 'reboot' to restart.")
    return
  end
  printError(tostring(err))
  print("Restarting in 5 seconds...")
  sleep(5)
end
