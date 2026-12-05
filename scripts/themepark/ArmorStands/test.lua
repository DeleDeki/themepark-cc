

local anim = require("animatronic")

-- Your characters: anim.find("<armor stand name>")
local host = anim.find("Test")
local cast = { host }

local LOOP_WHILE_ON = true  -- true = keep repeating while the signal stays on (lever)
local RESET_AFTER = true     -- put everyone back home afterwards

-

local sequences = {

  back = function()
    host:pose("play1", 0.4)
    host:pose("play2", 0.4)
    host:pose("play1", 0.4)
    host:pose("play2", 0.4)
    host:pose("play1", 0.4)
    host:pose("play2", 0.4)
    host:pose("play1", 0.4)
    host:pose("play2", 0.4)
    host:pose("bow", 0.5)
  end,
}

-------------------------------------------------------------------------------

local function play(side)
  print("Playing '" .. side .. "'")
  local ok, err = pcall(sequences[side])
  if not ok then printError("Sequence '" .. side .. "' stopped: " .. tostring(err)) end
  if RESET_AFTER then anim.resetAll(cast, 0.6) end
end

local wasOn = {}
for side in pairs(sequences) do
  wasOn[side] = redstone.getInput(side)
  print("Waiting for redstone on " .. side)
end

while true do
  local played = false
  for side in pairs(sequences) do
    local on = redstone.getInput(side)
    if on and (LOOP_WHILE_ON or not wasOn[side]) then
      play(side)
      played = true
      on = redstone.getInput(side)
    end
    wasOn[side] = on
  end
  if not played then os.pullEvent("redstone") end
end
