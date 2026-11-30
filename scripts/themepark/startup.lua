--[[
  RIDE CONTROLLER for CC:Tweaked
  ------------------------------
  Save this file as  startup.lua  on the ride's computer.
  The computer runs it on every boot, so after a chunk unloads and loads
  again (or the server restarts) the ride simply starts its sequence over.

  Create clutch reminder:
    redstone ON  (power 15) = clutch disengaged = ride STOPS
    redstone OFF (power 0)  = clutch engaged    = ride SPINS

  Hold Ctrl+T on the computer to stop the script so you can edit it,
  then type  reboot  to start it again.
]]

------------------------------------------------------------------
--                          SETTINGS
------------------------------------------------------------------

-- Shown at the top of the monitor(s)
local RIDE_NAME = "Tea Cups"

-- "auto"   : starts by itself and loops the sequence forever
-- "button" : waits for a button press, runs the sequence once, waits again
local MODE = "auto"

-- Sides of the computer: "top" "bottom" "left" "right" "front" "back"
local RIDE_SIDE   = "back"   -- redstone to the clutch(es)
local DOOR_SIDE   = "left"   -- redstone to the doors / gates
local BUTTON_SIDE = "right"  -- start button (only used in button mode)

-- Door signal strength. Swap the two numbers if your doors open on 0.
local DOOR_OPEN   = 15
local DOOR_CLOSED = 0

-- The power that makes the ride stand still (15 for a Create clutch).
-- Used while waiting for the button, and whenever the script stops.
local STOP_POWER = 15

-- Button mode: tapping an advanced monitor also starts the ride
local TOUCH_TO_START = true

-- Monitor text
local TEXT_BOARD     = "BOARD NOW"
local TEXT_COUNTDOWN = "Departs in %ds"    -- %d becomes the seconds left
local TEXT_WAITING   = "Waiting to start"  -- button mode, before a press
local TEXT_RUNNING   = "RIDE OPERATING"
local TEXT_STAY_AWAY = "Please step away"
local TEXT_CLOSED    = "RIDE CLOSED"

-- THE SEQUENCE ----------------------------------------------------
--   time   = seconds this step lasts (decimals like 0.5 are fine)
--   power  = redstone strength 0-15 sent out of RIDE_SIDE
--   status = "boarding"  -> doors open, monitor says BOARD NOW
--            "operating" -> doors shut, monitor says RIDE OPERATING
--   extra  = optional, more outputs for this step, for example
--            { time = 10, power = 0, status = "operating", extra = { right = 15 } }
--            to also power a gearshift (reverse), a second clutch, lights...
--            Any extra side a step doesn't list is set to 0 during that step.
--
-- Tip: keep a short "operating" step at STOP power right after boarding,
-- so the doors are shut before the ride starts moving.
local STEPS = {
  { time = 20, power = 15, status = "boarding"  }, -- guests get on, ride stopped
  { time = 3,  power = 15, status = "operating" }, -- doors close
  { time = 25, power = 0,  status = "operating" }, -- ride runs
  { time = 5,  power = 15, status = "operating" }, -- ride stops and settles
}

------------------------------------------------------------------
--             (no need to edit anything below here)
------------------------------------------------------------------

local VALID_SIDES = { top = true, bottom = true, left = true, right = true, front = true, back = true }
local extraSides = {}  -- every side used by any step's "extra"
local monitors = {}
local shown = {}       -- what the monitors currently show

local function fail(msg) error(msg, 0) end

local function checkSide(name, side)
  if not VALID_SIDES[side] then
    fail(name .. ' must be "top", "bottom", "left", "right", "front" or "back" (got ' .. tostring(side) .. ")")
  end
end

local function checkPower(name, p)
  if type(p) ~= "number" or p < 0 or p > 15 or p % 1 ~= 0 then
    fail(name .. " must be a whole number from 0 to 15 (got " .. tostring(p) .. ")")
  end
end

local function validate()
  if MODE ~= "auto" and MODE ~= "button" then fail('MODE must be "auto" or "button"') end
  checkSide("RIDE_SIDE", RIDE_SIDE)
  checkSide("DOOR_SIDE", DOOR_SIDE)
  if RIDE_SIDE == DOOR_SIDE then fail("RIDE_SIDE and DOOR_SIDE can't be the same side") end
  local used = { [RIDE_SIDE] = "RIDE_SIDE", [DOOR_SIDE] = "DOOR_SIDE" }
  if MODE == "button" then
    checkSide("BUTTON_SIDE", BUTTON_SIDE)
    if used[BUTTON_SIDE] then fail("BUTTON_SIDE is already used as " .. used[BUTTON_SIDE]) end
    used[BUTTON_SIDE] = "BUTTON_SIDE"
  end
  checkPower("DOOR_OPEN", DOOR_OPEN)
  checkPower("DOOR_CLOSED", DOOR_CLOSED)
  checkPower("STOP_POWER", STOP_POWER)

  if #STEPS == 0 then fail("STEPS needs at least one step") end
  for i, s in ipairs(STEPS) do
    local at = "Step " .. i
    if type(s.time) ~= "number" or s.time <= 0 then fail(at .. ": time must be more than 0 seconds") end
    checkPower(at .. ": power", s.power)
    if s.status ~= "boarding" and s.status ~= "operating" then
      fail(at .. ': status must be "boarding" or "operating"')
    end
    if s.extra ~= nil then
      if type(s.extra) ~= "table" then fail(at .. ": extra must look like { right = 15 }") end
      for side, p in pairs(s.extra) do
        checkSide(at .. ": extra side", side)
        if used[side] then fail(at .. ": extra side " .. side .. " is already used as " .. used[side]) end
        checkPower(at .. ": extra " .. side, p)
        extraSides[side] = true
      end
    end
  end
end

-- Redstone ----------------------------------------------------------

local function setOutputs(power, doorsOpen, extra)
  redstone.setAnalogOutput(DOOR_SIDE, doorsOpen and DOOR_OPEN or DOOR_CLOSED)
  redstone.setAnalogOutput(RIDE_SIDE, power)
  for side in pairs(extraSides) do
    redstone.setAnalogOutput(side, (extra and extra[side]) or 0)
  end
end

-- Monitors ------------------------------------------------------------

-- Pick the biggest text scale that still fits the longest line
local function fitScale(m)
  local need = #RIDE_NAME
  for _, t in ipairs({ TEXT_BOARD, TEXT_WAITING, TEXT_RUNNING, TEXT_STAY_AWAY,
                       TEXT_CLOSED, string.format(TEXT_COUNTDOWN, 999) }) do
    need = math.max(need, #t)
  end
  for scale = 5, 0.5, -0.5 do
    m.setTextScale(scale)
    local w, h = m.getSize()
    if w >= need + 2 and h >= 4 then return end
  end
end

-- Finds every monitor: touching the computer or on a wired modem network
local function setupMonitors()
  monitors = { peripheral.find("monitor") }
  for _, m in ipairs(monitors) do pcall(fitScale, m) end
end

-- Splits text over several lines if the monitor is too narrow for it
local function wrap(text, w, out)
  if text == "" then return end
  if #text <= w then out[#out + 1] = text; return end
  local line = ""
  for word in text:gmatch("%S+") do
    if line == "" then
      line = word
    elseif #line + 1 + #word <= w then
      line = line .. " " .. word
    else
      out[#out + 1] = line
      line = word
    end
  end
  if line ~= "" then out[#out + 1] = line end
end

local function drawOn(m, title, sub, bg)
  local w, h = m.getSize()
  m.setBackgroundColor(m.isColor() and bg or colors.black)
  m.setTextColor(colors.white)
  m.clear()
  local lines = {}
  wrap(RIDE_NAME, w, lines)
  local gap = #lines + 1
  lines[gap] = ""
  wrap(title, w, lines)
  wrap(sub, w, lines)
  if h < #lines then table.remove(lines, gap) end
  local top = math.floor((h - #lines) / 2) + 1
  for i, text in ipairs(lines) do
    m.setCursorPos(math.floor((w - #text) / 2) + 1, top + i - 1)
    m.write(text)
  end
end

-- status: "boarding", "operating" or "closed"
-- secondsLeft: boarding countdown, or nil for "waiting to start"
local function draw(status, secondsLeft, force)
  if not force and shown.status == status and shown.left == secondsLeft then return end
  shown.status, shown.left = status, secondsLeft

  local title, sub, bg
  if status == "boarding" then
    title, bg = TEXT_BOARD, colors.green
    sub = secondsLeft and string.format(TEXT_COUNTDOWN, secondsLeft) or TEXT_WAITING
  elseif status == "operating" then
    title, sub, bg = TEXT_RUNNING, TEXT_STAY_AWAY, colors.red
  else
    title, sub, bg = TEXT_CLOSED, "", colors.gray
  end
  -- pcall: a monitor in an unloading chunk can vanish mid-draw
  for _, m in ipairs(monitors) do pcall(drawOn, m, title, sub, bg) end
end

local function drawTerminal(line1, line2)
  term.setBackgroundColor(colors.black)
  term.setTextColor(colors.white)
  term.clear()
  term.setCursorPos(1, 1)
  print("Ride controller: " .. RIDE_NAME .. " (" .. MODE .. " mode)")
  print("")
  print(line1)
  print(line2)
  print("")
  print("Hold Ctrl+T to stop and edit.")
end

-- Waiting ---------------------------------------------------------------

-- Events that can show up at any time
local function handleEvent(ev)
  if ev == "peripheral" or ev == "peripheral_detach" or ev == "monitor_resize" then
    setupMonitors()
    if shown.status then draw(shown.status, shown.left, true) end
  end
end

-- Waits `seconds`, calling onSecond(secondsLeft) about once per second
local function waitFor(seconds, onSecond)
  local finish = os.clock() + seconds
  while true do
    local left = finish - os.clock()
    if left <= 0.01 then return end
    onSecond(left)
    local timer = os.startTimer(math.min(1, left))
    while true do
      local ev, p1 = os.pullEvent()
      if ev == "timer" and p1 == timer then break end
      handleEvent(ev)
    end
  end
end

-- Seconds until boarding ends: this step plus any boarding steps right after it
local function boardingLeft(i, left, looping)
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
  return math.ceil(total - 0.01)
end

local function runStep(i, looping)
  local s = STEPS[i]
  setOutputs(s.power, s.status == "boarding", s.extra)
  waitFor(s.time, function(left)
    if s.status == "boarding" then
      draw("boarding", boardingLeft(i, left, looping))
    else
      draw("operating")
    end
    drawTerminal(string.format("Step %d/%d  %s  power %d", i, #STEPS, s.status, s.power),
                 string.format("Time left in step: %ds", math.ceil(left - 0.01)))
  end)
end

-- Button mode: doors open, ride stopped, until the button is pressed
local function waitForStart()
  setOutputs(STOP_POWER, true, nil)
  draw("boarding", nil)
  drawTerminal("Waiting for the start button (" .. BUTTON_SIDE .. ")", "")
  local wasOn = redstone.getInput(BUTTON_SIDE)
  while true do
    local ev = os.pullEvent()
    if ev == "redstone" then
      local on = redstone.getInput(BUTTON_SIDE)
      if on and not wasOn then return end
      wasOn = on
    elseif ev == "monitor_touch" and TOUCH_TO_START then
      return
    else
      handleEvent(ev)
    end
  end
end

-- Main ----------------------------------------------------------------------

local function main()
  validate()
  setupMonitors()
  if MODE == "auto" then
    while true do
      for i = 1, #STEPS do runStep(i, true) end
    end
  else
    while true do
      waitForStart()
      for i = 1, #STEPS do runStep(i, false) end
    end
  end
end

-- Never let an error stop the park: show it, wait a moment, start over.
while true do
  local ok, err = pcall(main)
  pcall(setOutputs, STOP_POWER, false, nil)
  pcall(setupMonitors)
  pcall(draw, "closed", nil, true)

  if err == "Terminated" then
    term.setBackgroundColor(colors.black)
    term.clear()
    term.setCursorPos(1, 1)
    print("Ride controller stopped.")
    print("Type 'reboot' to start it again.")
    return
  end

  printError("Ride controller error: " .. tostring(err))
  print("Restarting in 5 seconds...")
  sleep(5)
end
