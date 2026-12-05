--[[
  scene.lua - play an animatronic sequence when a redstone signal turns on.
  Works on a normal computer with the CC: Armor Stands mod on the server.

  1. Name your armor stands (name tag, or the name field in Armor Statues),
     e.g. "host" and "dancer", and put them within range of this computer.
     Run "stands" to check the computer can see them.
  2. Write your sequence in the sequences table below.
  3. Wire a button / lever / ride sensor into the side you named.
  4. Run:  scene      (rename to startup.lua to start with the server)

  Each signal plays the sequence once; presses during a show are ignored.
]]

local anim = require("animatronic")

-- Your characters: anim.find("<armor stand name>")
local host = anim.find("host")
local dancer = anim.find("dancer")
local cast = { host, dancer }

local LOOP_WHILE_ON = false  -- true = keep repeating while the signal stays on (lever)
local RESET_AFTER = true     -- put everyone back home afterwards

--[[
  Lines run top to bottom; each finishes before the next starts.

    host:pose("arms_up", 0.5)      move to a pose over 0.5 seconds (built-in or saved in posemaker)
    host:wave(3)  host:nod(2)  host:talk(4)
    host:walk(2, 0, 1.5)           walk 2 blocks east over 1.5 s (dx east, dz south)
    host:forward(2, 1.5)           walk 2 blocks the way it faces
    host:turn(90, 0.5)             turn right 90 degrees (negative = left)
    host:play({ {"arms_up", 0.4}, {"arms_out", 0.4} }, 3)   list of poses, 3 times
    anim.wait(2)                   hold still for 2 seconds

  Things at the same time:
    anim.together(
      function() host:wave(3) end,
      function() dancer:pose("arms_up", 0.5); dancer:nod(2) end
    )
]]

local sequences = {

  -- Plays when redstone turns on at the BACK of the computer
  back = function()
    anim.together(
      function() host:pose("look_left", 0.4) end,
      function() dancer:pose("look_right", 0.4) end
    )

    anim.together(
      function() host:wave(3) end,
      function() dancer:nod(3) end
    )

    host:pose("hold_mic", 0.4)
    anim.together(
      function() host:talk(4) end,
      function() dancer:play({ { "arms_up", 0.4 }, { "arms_out", 0.4 } }, 5) end
    )

    dancer:forward(1.5, 1)
    dancer:turn(360, 0.8)
    dancer:forward(-1.5, 1)

    anim.together(
      function() host:pose("bow", 0.5) end,
      function() dancer:pose("bow", 0.5) end
    )
    anim.wait(1)
  end,

  -- More sides = more scenes:
  -- left = function()
  --   host:pose("point", 0.3)
  --   host:talk(2)
  -- end,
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
