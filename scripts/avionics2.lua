local dfpwm = require("cc.audio.dfpwm")
local aeroApi = aero or aerodynamics

if not aeroApi then
    error("CC:Sable aero API not found")
end


local AIRPORTS = {

    SPAWN = {
        x = 97,
        z = 329,
        elevation = 62,
        radius = 500
    },

    HOME = {
        x = -657,
        z = -312,
        elevation = 71,
        radius = 500
    },

    THEMEPARK = {
        x = 661,
        z = -756,
        elevation = 65,
        radius = 700
    },

}


local RUNWAYS = {

}

local RUNWAY = {

    FILE = "runways.db",
    DEFAULT_WIDTH = 9,
    GLIDE_SLOPE = 3.0,
    AIM_FRACTION = 0.15,
    AIM_MAX = 40,
    APPROACH_RANGE = 3000,
    DRAW_RANGE = 4000,
    MARKING_RANGE = 1000,
    GUIDANCE_ALIGN = 45,
    LOC_FULL_SCALE = 5,
    GS_FULL_SCALE = 1.4,
    EXTENDED_CENTERLINE = 900,
    PAPI = true,
    FEEDS_AGL = true,
}


local TERRAIN = {

    FOLDER = "terrain",
    ENABLED = true,
    COLUMNS = 18,
    RINGS = 22,
    NEAR_RING = 4,          
    VIEW_RANGE = 2500,
    RELATIVE_COLOR = true,
    RED_BELOW = 0,
    AMBER_BELOW = 10,
    PREDICTIVE = true,
    LOOKAHEAD = 20,            
    STEP = 0.5,
    CAUTION_TIME = 20,
    CAUTION_CLEARANCE = 10,    
    WARNING_TIME = 8,          
    WARNING_CLEARANCE = 4,
    MIN_SPEED = 3,
    INHIBIT_IN_AIRPORT = true,
    INHIBIT_ON_APPROACH = true,
    FINAL_DISTANCE = 400,
    FEEDS_AGL = true,
    MAX_TILES = 64,
    OFFSET_FILE = "terrain_offset",
}


local BANK_EULER_AXIS = 3
local PITCH_EULER_AXIS = 1

local BANK_SIGN = 1
local PITCH_SIGN = -1

local BANK_ZERO_DEG = 0
local PITCH_ZERO_DEG = 0


local HEADING = {
    FORWARD = { 0, 0, 1 },
    OFFSET = 0,
    INVERT = false,
    SOURCE = "orientation",
}


local AIRPORT_GROUND_INHIBIT_HEIGHT = 10
local BANK_WARNING_ANGLE = 40
local BANK_WARNING_REPEAT = 3
local STALL_MIN_SPEED = 2
local STALL_CLIMB_ARM_ANGLE = 30
local STALL_ARM_HOLD = 3.0
local STALL_EFFECTIVE_SPEED = 32
local STALL_VERTICAL_ACCEL = -0.8
local STALL_LOW_VS = 4
local STALL_WARNING_REPEAT = 1.2
local PRESSURE_REFERENCE_ALTITUDE = 63





local OVERSPEED_SPEED = 40
local OVERSPEED_REPEAT = 1.0

local SINK_RATE_THRESHOLD = -8
local SINK_RATE_MAX_AGL = 40
local SINK_RATE_REPEAT = 2.5

local PULL_UP_TERRAIN_DISTANCE = 7
local PULL_UP_REPEAT = 1.5

local TERRAIN_REPEAT = 1.2
local TERRAIN_MIN_SPEED = 0.5
local TERRAIN_MIN_VERTICAL_SPEED = 0.2

local RETARD_AGL = 5
local THRUST_OFF_FROM = nil
local THRUST_TAKEOFF_FROM = 14
local RETARD_THRUST_THRESHOLD = 0
local RETARD_REPEAT = 1.2

--Sounds
local SOUND_BANK = "bank_angle.dfpwm"
local SOUND_STALL = "stall.dfpwm"
local SOUND_OVERSPEED = "overspeed.dfpwm"
local SOUND_SINK_RATE = "sink_rate.dfpwm"
local SOUND_PULL_UP = "pull_up.dfpwm"
local SOUND_TERRAIN = "terrain.dfpwm"
local SOUND_APPROACHING_MINIMUMS = "approaching_minimums.dfpwm"
local SOUND_MINIMUMS = "minimums.dfpwm"
local SOUND_RETARD = "retard.dfpwm"
local SOUND_TERRAIN_AHEAD = "terrain_ahead.dfpwm"

local ALTITUDE_CALLOUTS = {
    { altitude = 30, sound = "30.dfpwm" },
    { altitude = 20, sound = "20.dfpwm", after = SOUND_APPROACHING_MINIMUMS },
    { altitude = 10, sound = "10.dfpwm", after = SOUND_MINIMUMS },
}



local DISPLAY = {

 
    PIXELS_PER_BLOCK = 64,
    FRAME_INTERVAL = 0.05,

  
    -- Smaller = runways look bigger, but less pitch fits on screen.
    FOV = 64,

   
    EYE_HEIGHT = 1.6,

    -- nil = auto (2x text on big screens). Or force 1 / 2.
    TEXT_SIZE = nil,

    -- Perspective grid on the ground (speed / height cue).
    GROUND_GRID = true,
    GRID_SPACING = 64,
    GRID_RANGE = 640,

    -- Units visible on each tape.
    SPEED_RANGE = 24,
    ALT_RANGE = 80,
    VSI_RANGE = 12,

    -- How often to re-check the monitor size (blocks added/removed).
    RESIZE_CHECK = 5,
}

local COL = {
    white = 0xF4F4F4,
    black = 0x000000,
    shadow = 0x000000,
    grey = 0x9AA0A6,
    darkGrey = 0x4A4F55,
    tapeBg = 0x1B1F24,
    tapeEdge = 0x5A6068,
    infoBg = 0x0D0F12,
    cyan = 0x35D7FF,
    magenta = 0xFF4FD8,
    green = 0x46F06A,
    amber = 0xFFB000,
    yellow = 0xFFE84A,
    red = 0xFF2A2A,
    ground = 0x6B4A2B,
    groundHatch = 0x8C6640,
    acYellow = 0xFFD21F,
    grid = 0x86A06A,
    rwyEdge = 0xF4F4F4,
    papiWhite = 0xFFFFFF,
    papiRed = 0xFF2020,
}

local WARN_COLORS = {
    red = { bg = COL.red, fg = COL.white },
    amber = { bg = COL.amber, fg = COL.black },
    yellow = { bg = COL.yellow, fg = COL.black },
}

-- Sky / ground gradient stops: { k, r, g, b }
-- k ~ sine of the angle above (+) / below (-) the horizon.
local SKY_STOPS = {
    { 0.00, 170, 208, 240 },
    { 0.05, 126, 178, 232 },
    { 0.14, 86, 145, 218 },
    { 0.30, 56, 112, 200 },
    { 0.55, 38, 86, 176 },
    { 0.85, 26, 64, 148 },
}

local GROUND_STOPS = {
    { 0.00, 150, 160, 120 },
    { -0.03, 118, 140, 84 },
    { -0.09, 96, 124, 64 },
    { -0.20, 80, 108, 50 },
    { -0.40, 66, 92, 40 },
    { -0.75, 52, 76, 32 },
}

local ASPHALT = { 62, 66, 72 }
local MARKING = { 236, 236, 236 }



local gpu = peripheral.find("tm_gpu")
local speaker = peripheral.find("speaker")
local optical = peripheral.find("optical_sensor")

-- Fallback optical detection
if not optical then
    for _, name in ipairs(peripheral.getNames()) do
        local p = peripheral.wrap(name)
        if p and type(p.hasHit) == "function" and type(p.getDistance) == "function" then
            optical = p
            break
        end
    end
end

if not gpu then
    error("No Tom's Peripherals GPU (tm_gpu) found")
end

if not speaker then
    error("No speaker found")
end

if not optical then
    error("No optical sensor found")
end

if not sublevel then
    error("CC:Sable sublevel API not found")
end


-- =========================================================
-- HELPERS
-- =========================================================

local floor, ceil, abs, sqrt = math.floor, math.ceil, math.abs, math.sqrt
local sin, cos, rad, deg = math.sin, math.cos, math.rad, math.deg
local min, max = math.min, math.max

local function round(n)
    if n >= 0 then
        return floor(n + 0.5)
    else
        return ceil(n - 0.5)
    end
end

local function clamp(n, low, high)
    return max(low, min(high, n))
end

local function normalizeDegrees(angle)
    angle = angle % 360
    if angle > 180 then
        angle = angle - 360
    end
    return angle
end

local function atan2(y, x)
    if math.atan2 then
        return math.atan2(y, x)
    end
    if x > 0 then
        return math.atan(y / x)
    elseif x < 0 and y >= 0 then
        return math.atan(y / x) + math.pi
    elseif x < 0 and y < 0 then
        return math.atan(y / x) - math.pi
    elseif x == 0 and y > 0 then
        return math.pi / 2
    elseif x == 0 and y < 0 then
        return -math.pi / 2
    end
    return 0
end

-- Signed smallest difference a - b in degrees (-180..180)
local function angleDiff(a, b)
    return normalizeDegrees(a - b)
end

local function compass(dx, dz)
    return deg(atan2(dx, -dz)) % 360
end

local function fmtDist(d)
    if d >= 10000 then
        return string.format("%dk", round(d / 1000))
    elseif d >= 1000 then
        return string.format("%.1fk", d / 1000)
    end
    return tostring(round(d))
end

local function runwayIdent(course)
    local n = round(course / 10) % 36
    if n == 0 then n = 36 end
    return string.format("%02d", n)
end



local soundQueue = {}
local currentlyPlaying = nil
local queueOrder = 0

local function soundAlreadyQueued(path)
    if currentlyPlaying == path then
        return true
    end
    for _, sound in ipairs(soundQueue) do
        if sound.path == path then
            return true
        end
    end
    return false
end

local function queueSound(path, priority)
    if not fs.exists(path) then
        return
    end
    if soundAlreadyQueued(path) then
        return
    end
    queueOrder = queueOrder + 1
    table.insert(soundQueue, {
        path = path,
        priority = priority or 1,
        order = queueOrder
    })
    table.sort(soundQueue, function(a, b)
        if a.priority == b.priority then
            return a.order < b.order
        end
        return a.priority > b.priority
    end)
end

local function playSound(path)
    currentlyPlaying = path
    local file = fs.open(path, "rb")
    if not file then
        currentlyPlaying = nil
        return
    end
    local decoder = dfpwm.make_decoder()
    while true do
        local chunk = file.read(16 * 1024)
        if not chunk then
            break
        end
        local buffer = decoder(chunk)
        while not speaker.playAudio(buffer) do
            os.pullEvent("speaker_audio_empty")
        end
    end
    file.close()
    currentlyPlaying = nil
end

local function audioLoop()
    while true do
        if #soundQueue > 0 then
            local sound = table.remove(soundQueue, 1)
            playSound(sound.path)
        else
            sleep(0.05)
        end
    end
end



local sides = { "top", "bottom", "left", "right", "front", "back" }

local function getRawThrust()
    local strongest = 0
    for _, side in ipairs(sides) do
        if not peripheral.isPresent(side) then
            local value = redstone.getAnalogInput(side)
            if value > strongest then
                strongest = value
            end
        end
    end
    return strongest
end

local function decodeThrust(raw)
    return {
        raw = raw,
        power = (THRUST_OFF_FROM and raw >= THRUST_OFF_FROM) and 0 or raw,
        off = THRUST_OFF_FROM ~= nil and raw >= THRUST_OFF_FROM,
        takeoff = not (THRUST_OFF_FROM and raw >= THRUST_OFF_FROM) and raw >= THRUST_TAKEOFF_FROM
    }
end




local function getClosestAirport(position)
    local closestName = nil
    local closest = nil
    local closestDistance = math.huge
    for name, airport in pairs(AIRPORTS) do
        local dx = position.x - airport.x
        local dz = position.z - airport.z
        local distance = sqrt(dx * dx + dz * dz)
        if distance < closestDistance then
            closestName = name
            closest = airport
            closestDistance = distance
        end
    end
    return closestName, closest, closestDistance
end




local warningText = nil
local warningUntil = 0
local warningColor = "red"

local function showWarning(text, duration, color)
    warningText = text
    warningUntil = os.clock() + duration
    warningColor = color or "red"
end



local function getPressureRatio(position)
    local currentPressure = 1
    local referencePressure = 1

    local okCurrent, resultCurrent = pcall(aeroApi.getAirPressure, position)
    if okCurrent and type(resultCurrent) == "number" and resultCurrent > 0 then
        currentPressure = resultCurrent
    end

    local referencePosition = vector.new(position.x, PRESSURE_REFERENCE_ALTITUDE, position.z)

    local okReference, resultReference = pcall(aeroApi.getAirPressure, referencePosition)
    if okReference and type(resultReference) == "number" and resultReference > 0 then
        referencePressure = resultReference
    end

    return clamp(currentPressure / referencePressure, 0.05, 2)
end





local function quatComponents(q)
    if type(q) ~= "table" then
        return nil
    end
    local x, y, z, w
    if type(q.v) == "table" and type(q.a) == "number" then
        x, y, z, w = q.v.x, q.v.y, q.v.z, q.a
    elseif type(q.w) == "number" then
        x, y, z, w = q.x, q.y, q.z, q.w
    else
        return nil
    end
    local n = sqrt(x * x + y * y + z * z + w * w)
    if n < 1e-9 then
        return nil
    end
    return x / n, y / n, z / n, w / n
end

local function quatRotate(qx, qy, qz, qw, vx, vy, vz)
    local tx = 2 * (qy * vz - qz * vy)
    local ty = 2 * (qz * vx - qx * vz)
    local tz = 2 * (qx * vy - qy * vx)
    return vx + qw * tx + (qy * tz - qz * ty),
           vy + qw * ty + (qz * tx - qx * tz),
           vz + qw * tz + (qx * ty - qy * tx)
end

local lastHeading = 0

local function getFlightData()
    local pose = sublevel.getLogicalPose()
    local velocity = sublevel.getLinearVelocity()

    local euler = { pose.orientation:toEuler() }

    local rawBank = deg(euler[BANK_EULER_AXIS])
    local rawPitch = deg(euler[PITCH_EULER_AXIS])

    local bank = normalizeDegrees((rawBank - BANK_ZERO_DEG) * BANK_SIGN)
    local pitch = normalizeDegrees((rawPitch - PITCH_ZERO_DEG) * PITCH_SIGN)

    local speed = sqrt(velocity.x * velocity.x + velocity.y * velocity.y + velocity.z * velocity.z)
    local horizontalSpeed = sqrt(velocity.x * velocity.x + velocity.z * velocity.z)
    local verticalSpeed = velocity.y
    local flightPathAngle = deg(atan2(verticalSpeed, horizontalSpeed))
    local aoa = normalizeDegrees(pitch - flightPathAngle)

    local pressureRatio = getPressureRatio(pose.position)
    local effectiveSpeed = speed * pressureRatio

    -- Heading (nose direction) from the orientation quaternion.
    local heading = lastHeading
    local qx, qy, qz, qw = quatComponents(pose.orientation)
    if qx then
        local f = HEADING.FORWARD
        local fx, _, fz = quatRotate(qx, qy, qz, qw, f[1], f[2], f[3])
        if fx * fx + fz * fz > 1e-4 then
            heading = compass(fx, fz)
        end
    elseif euler[2] then
        heading = (180 - deg(euler[2])) % 360
    end
    if HEADING.INVERT then
        heading = 360 - heading
    end
    heading = (heading + HEADING.OFFSET) % 360
    lastHeading = heading

    local track = heading
    if horizontalSpeed > 0.3 then
        track = compass(velocity.x, velocity.z)
    end

    local viewHeading = heading
    if HEADING.SOURCE == "track" and horizontalSpeed > 1 then
        viewHeading = track
    end

    return {
        pose = pose,
        position = pose.position,
        velocity = velocity,
        altitude = pose.position.y,
        bank = bank,
        pitch = pitch,
        heading = viewHeading,
        track = track,
        speed = speed,
        horizontalSpeed = horizontalSpeed,
        effectiveSpeed = effectiveSpeed,
        pressureRatio = pressureRatio,
        verticalSpeed = verticalSpeed,
        flightPathAngle = flightPathAngle,
        aoa = aoa
    }
end




local lastBank = -100
local lastStall = -100
local lastOverspeed = -100
local lastSinkRate = -100
local lastPullUp = -100
local lastTerrain = -100
local lastRetard = -100
local lastTerrainAhead = -100

local previousAGL = nil
local previousAirport = nil

local previousAltitude = nil
local previousAltitudeTime = nil
local altitudeTrendVS = 0

local previousVerticalSpeed = nil
local verticalAcceleration = 0

local lastSteepClimb = -100




local function updateWarnings(data, thrust, runwayElevation, taws)
    local now = os.clock()

    -- MOTION TREND
    if previousAltitude and previousAltitudeTime then
        local dt = now - previousAltitudeTime
        if dt > 0 then
            altitudeTrendVS = (data.altitude - previousAltitude) / dt
            if previousVerticalSpeed then
                local rawVerticalAcceleration = (data.verticalSpeed - previousVerticalSpeed) / dt
                verticalAcceleration = verticalAcceleration * 0.75 + rawVerticalAcceleration * 0.25
            end
        end
    end

    previousAltitude = data.altitude
    previousAltitudeTime = now
    previousVerticalSpeed = data.verticalSpeed

    local descending = data.verticalSpeed < -0.05 and altitudeTrendVS < -0.05

    -- AIRPORT / AGL
    local airportName, airport, airportDistance = getClosestAirport(data.pose.position)

    local insideAirport = airport and airportDistance <= airport.radius

    local agl = nil
    if insideAirport then
        agl = data.altitude - (runwayElevation or airport.elevation)
    end

    -- GROUND INHIBIT
    local airportGroundInhibit = insideAirport and agl ~= nil and math.abs(agl) <= AIRPORT_GROUND_INHIBIT_HEIGHT

    -- MOVEMENT
    local aircraftMoving = data.speed > TERRAIN_MIN_SPEED or math.abs(data.verticalSpeed) > TERRAIN_MIN_VERTICAL_SPEED

    -- TERRAIN (disabled anywhere inside airport radius)
    local terrainDetected = false
    local terrainDistance = nil
    if not insideAirport and aircraftMoving then
        terrainDetected = optical.hasHit()
        if terrainDetected then
            terrainDistance = optical.getDistance()
        end
    end

    -- PREDICTIVE TERRAIN (look-ahead), same airport inhibit as the laser
    if taws and TERRAIN.INHIBIT_IN_AIRPORT and insideAirport then
        taws = nil
    end

    -- PULL UP
    local pullUp = not insideAirport and terrainDetected and terrainDistance ~= nil
        and terrainDistance <= PULL_UP_TERRAIN_DISTANCE

    -- STALL ARMING (not within 10 blocks of runway elevation)
    if not airportGroundInhibit and data.flightPathAngle >= STALL_CLIMB_ARM_ANGLE and data.verticalSpeed > 0 then
        lastSteepClimb = now
    end

    local stallArmed = not airportGroundInhibit and (now - lastSteepClimb) <= STALL_ARM_HOLD

    local collapsingClimb = verticalAcceleration <= STALL_VERTICAL_ACCEL
        and data.effectiveSpeed <= STALL_EFFECTIVE_SPEED

    local nearlyOutOfClimb = data.verticalSpeed <= STALL_LOW_VS
        and data.effectiveSpeed <= STALL_EFFECTIVE_SPEED

    local stall = data.speed >= STALL_MIN_SPEED and stallArmed and (collapsingClimb or nearlyOutOfClimb)

    -- OVERSPEED
    local overspeed = data.speed >= OVERSPEED_SPEED

    -- SINK RATE
    local sinkRate = agl and agl > 0 and descending and data.verticalSpeed <= SINK_RATE_THRESHOLD
        and agl <= SINK_RATE_MAX_AGL

    -- BANK ANGLE
    local bankAngle = math.abs(data.bank) >= BANK_WARNING_ANGLE

    -- RETARD (active even during ground inhibit - landing callout)
    local retard = agl and agl > 0 and agl <= RETARD_AGL and descending and not thrust.off
        and thrust.power > RETARD_THRUST_THRESHOLD

    -- NORMAL WARNING PRIORITY (all inhibited near runway elevation)
    if not airportGroundInhibit then
        if pullUp then
            showWarning("PULL UP", 0.5, "red")
            if now - lastPullUp >= PULL_UP_REPEAT then
                queueSound(SOUND_PULL_UP, 100)
                lastPullUp = now
            end
        elseif taws and taws.warning then
            showWarning("PULL UP", 0.5, "red")
            if now - lastPullUp >= PULL_UP_REPEAT then
                queueSound(SOUND_PULL_UP, 98)
                lastPullUp = now
            end
        elseif terrainDetected then
            showWarning("TERRAIN", 0.5, "red")
            if now - lastTerrain >= TERRAIN_REPEAT then
                queueSound(SOUND_TERRAIN, 95)
                lastTerrain = now
            end
        elseif taws and taws.caution then
            showWarning("TERRAIN AHEAD", 0.5, "amber")
            if now - lastTerrainAhead >= TERRAIN_REPEAT then
                if fs.exists(SOUND_TERRAIN_AHEAD) then
                    queueSound(SOUND_TERRAIN_AHEAD, 92)
                else
                    queueSound(SOUND_TERRAIN, 92)
                end
                lastTerrainAhead = now
            end
        elseif stall then
            showWarning("STALL", 0.5, "red")
            if now - lastStall >= STALL_WARNING_REPEAT then
                queueSound(SOUND_STALL, 90)
                lastStall = now
            end
        elseif overspeed then
            showWarning("OVERSPEED", 0.5, "red")
            if now - lastOverspeed >= OVERSPEED_REPEAT then
                queueSound(SOUND_OVERSPEED, 85)
                lastOverspeed = now
            end
        elseif sinkRate then
            showWarning("SINK RATE", 0.5, "amber")
            if now - lastSinkRate >= SINK_RATE_REPEAT then
                queueSound(SOUND_SINK_RATE, 80)
                lastSinkRate = now
            end
        elseif bankAngle then
            showWarning("BANK ANGLE", 0.5, "amber")
            if now - lastBank >= BANK_WARNING_REPEAT then
                queueSound(SOUND_BANK, 60)
                lastBank = now
            end
        end
    else
        -- Remove any existing normal warning text while on/near the runway.
        warningText = nil
    end

    -- RETARD
    if retard then
        showWarning("RETARD", 0.5, "yellow")
        if now - lastRetard >= RETARD_REPEAT then
            queueSound(SOUND_RETARD, 20)
            lastRetard = now
        end
    end

    -- ALTITUDE CALLOUTS
    if insideAirport then
        if previousAirport ~= airportName then
            previousAGL = nil
            previousAirport = airportName
        end
        if previousAGL and descending then
            for _, callout in ipairs(ALTITUDE_CALLOUTS) do
                if previousAGL > callout.altitude and agl <= callout.altitude then
                    queueSound(callout.sound, 30)
                    if callout.after then
                        queueSound(callout.after, 30)
                    end
                end
            end
        end
        previousAGL = agl
    else
        previousAGL = nil
        previousAirport = nil
    end

    return {
        airportName = airportName,
        airport = airport,
        insideAirport = insideAirport,
        airportDistance = airportDistance,
        airportGroundInhibit = airportGroundInhibit,
        agl = agl,
        terrainDetected = terrainDetected,
        terrainDistance = terrainDistance,
        descending = descending,
        stallArmed = stallArmed,
        taws = taws
    }
end


local terrain = {
    ok = false,
    cell = 8,
    tile = 64,
    tiles = {},
    count = 0,
    tick = 0,
    offset = 0,
}

function terrain.init()
    terrain.ok = false
    terrain.tiles, terrain.count = {}, 0
    local path = fs.combine(TERRAIN.FOLDER, "info.txt")
    if not TERRAIN.ENABLED or not fs.exists(path) then
        return
    end
    local f = fs.open(path, "r")
    local text = f.readAll()
    f.close()
    for k, v in text:gmatch("(%w+)=(%-?%d+)") do
        if k == "cell" then terrain.cell = tonumber(v) end
        if k == "tile" then terrain.tile = tonumber(v) end
    end
    terrain.ok = true

    terrain.offset = 0
    if fs.exists(TERRAIN.OFFSET_FILE) then
        local o = fs.open(TERRAIN.OFFSET_FILE, "r")
        terrain.offset = tonumber(o.readAll()) or 0
        o.close()
    end
end

function terrain.saveOffset()
    local f = fs.open(TERRAIN.OFFSET_FILE, "w")
    if f then
        f.write(tostring(terrain.offset))
        f.close()
    end
end

local function tileKey(tx, tz)
    return (tx + 30000) * 65536 + (tz + 30000)
end

function terrain.getTile(tx, tz)
    local key = tileKey(tx, tz)
    local t = terrain.tiles[key]
    if t ~= nil then
        if t then t.used = terrain.tick end
        return t
    end

    local path = fs.combine(TERRAIN.FOLDER, tx .. "_" .. tz .. ".bin")
    t = false
    if fs.exists(path) then
        local f = fs.open(path, "rb")
        local s = f and f.readAll()
        if f then f.close() end
        local n = terrain.tile * terrain.tile
        if s and #s >= 8 + 2 * n and s:sub(1, 4) == "TRN1" then
            local base = s:byte(5) + s:byte(6) * 256
            if base >= 32768 then base = base - 65536 end
            t = {
                h = s:sub(9, 8 + n),
                c = s:sub(9 + n, 8 + 2 * n),
                base = base,
                scale = s:byte(7),
                mips = {},
                used = terrain.tick,
            }
        end
    end

    -- evict the least recently used tile
    if terrain.count >= TERRAIN.MAX_TILES then
        local oldKey, oldUsed = nil, math.huge
        for k, v in pairs(terrain.tiles) do
            local u = v and v.used or -1
            if u < oldUsed then
                oldKey, oldUsed = k, u
            end
        end
        if oldKey then
            terrain.tiles[oldKey] = nil
            terrain.count = terrain.count - 1
        end
    end

    terrain.tiles[key] = t
    terrain.count = terrain.count + 1
    return t
end

-- Mip level k of a tile: flat table, size (64 >> k)^2, false = no data
local function tileMip(t, k)
    local m = t.mips[k]
    if m then
        return m
    end
    local T = terrain.tile
    m = {}
    if k == 1 then
        local s = T / 2
        local h, base, scale = t.h, t.base, t.scale
        for j = 0, s - 1 do
            for i = 0, s - 1 do
                local best = false
                for dj = 0, 1 do
                    local row = (2 * j + dj) * T + 2 * i + 1
                    for di = 0, 1 do
                        local v = h:byte(row + di)
                        if v > 0 then
                            v = base + (v - 1) * scale
                            if not best or v > best then best = v end
                        end
                    end
                end
                m[j * s + i + 1] = best
            end
        end
    else
        local prev = tileMip(t, k - 1)
        local ps = T / 2 ^ (k - 1)
        local s = ps / 2
        for j = 0, s - 1 do
            for i = 0, s - 1 do
                local a = prev[(2 * j) * ps + 2 * i + 1]
                local b = prev[(2 * j) * ps + 2 * i + 2]
                local c = prev[(2 * j + 1) * ps + 2 * i + 1]
                local d = prev[(2 * j + 1) * ps + 2 * i + 2]
                local best = a
                if b and (not best or b > best) then best = b end
                if c and (not best or c > best) then best = c end
                if d and (not best or d > best) then best = d end
                m[j * s + i + 1] = best
            end
        end
    end
    t.mips[k] = m
    return m
end

-- Height of cell (cx, cz) at mip level k (block Y, no offset). nil = no data.
function terrain.cellHeight(k, cx, cz)
    local s = terrain.tile / 2 ^ k
    local tx, tz = floor(cx / s), floor(cz / s)
    local t = terrain.getTile(tx, tz)
    if not t then
        return nil
    end
    local i, j = cx - tx * s, cz - tz * s
    if k == 0 then
        local v = t.h:byte(j * s + i + 1)
        if v == 0 then
            return nil
        end
        return t.base + (v - 1) * t.scale
    end
    return tileMip(t, k)[j * s + i + 1] or nil
end

-- Surface class at a world position: 0 ground, 1 forest, 2 water
function terrain.classAt(x, z)
    local T, cs = terrain.tile, terrain.cell
    local cx, cz = floor(x / cs), floor(z / cs)
    local tx, tz = floor(cx / T), floor(cz / T)
    local t = terrain.getTile(tx, tz)
    if not t then
        return 0
    end
    return t.c:byte((cz - tz * T) * T + (cx - tx * T) + 1) or 0
end

-- Highest block in the cell under (x, z), in altitude units (offset applied).
function terrain.heightAt(x, z)
    if not terrain.ok then
        return nil
    end
    local cs = terrain.cell
    local h = terrain.cellHeight(0, floor(x / cs), floor(z / cs))
    return h and (h + terrain.offset)
end

-- Smooth (bilinear) height for drawing at mip level k, offset applied.
function terrain.sample(x, z, k)
    local cs = terrain.cell * 2 ^ k
    local fx, fz = x / cs - 0.5, z / cs - 0.5
    local ix, iz = floor(fx), floor(fz)
    local ax, az = fx - ix, fz - iz
    local h00 = terrain.cellHeight(k, ix, iz)
    local h10 = terrain.cellHeight(k, ix + 1, iz)
    local h01 = terrain.cellHeight(k, ix, iz + 1)
    local h11 = terrain.cellHeight(k, ix + 1, iz + 1)
    if not (h00 and h10 and h01 and h11) then
        local any = h00 or h10 or h01 or h11
        if not any then
            return nil
        end
        h00, h10, h01, h11 = h00 or any, h10 or any, h01 or any, h11 or any
    end
    local top = h00 + (h10 - h00) * ax
    local bot = h01 + (h11 - h01) * ax
    return top + (bot - top) * az + terrain.offset
end

-- Lined up on short final to one of your runways?
function terrain.onFinal(appr)
    return appr ~= nil and appr.guidance and appr.dist < TERRAIN.FINAL_DISTANCE
        and math.abs(appr.locDev) < 10 and (not appr.gsDev or appr.gsDev > -1.5)
end

-- Look-ahead along the velocity vector.
-- Returns { caution = seconds|nil, warning = seconds|nil } or nil.
function terrain.predict(data, terrainUnder, appr)
    if not terrain.ok or not TERRAIN.PREDICTIVE or not terrainUnder then
        return nil
    end
    if data.speed < TERRAIN.MIN_SPEED then
        return nil
    end
    if TERRAIN.INHIBIT_ON_APPROACH and terrain.onFinal(appr) then
        return nil
    end

    local p, v = data.position, data.velocity
    local hs = data.horizontalSpeed
    local lx, lz = 0, 0
    if hs > 0.1 then
        lx, lz = -v.z / hs, v.x / hs
    end
    local nowClear = p.y - terrainUnder

    local caution, warning = nil, nil
    local step = TERRAIN.STEP
    for t = step, TERRAIN.LOOKAHEAD, step do
        local x, y, z = p.x + v.x * t, p.y + v.y * t, p.z + v.z * t
        local spread = 2 + hs * t * 0.08
        local h = terrain.heightAt(x, z)
        local hl = terrain.heightAt(x + lx * spread, z + lz * spread)
        local hr = terrain.heightAt(x - lx * spread, z - lz * spread)
        if hl and (not h or hl > h) then h = hl end
        if hr and (not h or hr > h) then h = hr end
        if h then
            local clear = y - h
            -- only when the gap is closing (rising terrain / descending)
            local closing = clear < nowClear - 1
            if not warning and t <= TERRAIN.WARNING_TIME
                and (clear < 0 or (closing and clear < TERRAIN.WARNING_CLEARANCE)) then
                warning = t
            end
            if not caution and t <= TERRAIN.CAUTION_TIME and closing and clear < TERRAIN.CAUTION_CLEARANCE then
                caution = t
            end
            if warning then
                break
            end
        end
    end
    if caution or warning then
        return { caution = caution, warning = warning }
    end
    return nil
end


-- =========================================================
-- RUNWAY DATABASE
-- =========================================================

local runways = {}
local runwayMode = "AUTO"   -- "AUTO" or an index into runways
local activeKey = nil       -- "<index>:<dir>" of the current approach

local function prepRunway(r)
    r.x1, r.z1, r.x2, r.z2, r.y = tonumber(r.x1), tonumber(r.z1), tonumber(r.x2), tonumber(r.z2), tonumber(r.y)
    if not (r.x1 and r.z1 and r.x2 and r.z2 and r.y) then
        return nil
    end
    local dx, dz = r.x2 - r.x1, r.z2 - r.z1
    local len = sqrt(dx * dx + dz * dz)
    if len < 2 then
        return nil
    end
    r.len = len
    r.ux, r.uz = dx / len, dz / len
    -- n = right-hand side when rolling from start to end
    r.nx, r.nz = -r.uz, r.ux
    r.width = tonumber(r.width) or RUNWAY.DEFAULT_WIDTH
    r.course = compass(r.ux, r.uz)
    r.name = r.name or "RWY"
    return r
end

local function runwayLabel(r)
    return runwayIdent(r.course) .. "/" .. runwayIdent((r.course + 180) % 360)
end

local function saveRunways()
    local out = {}
    for _, r in ipairs(runways) do
        if not r.builtin then
            out[#out + 1] = { name = r.name, x1 = r.x1, z1 = r.z1, x2 = r.x2, z2 = r.z2, y = r.y, width = r.width }
        end
    end
    local f = fs.open(RUNWAY.FILE, "w")
    if f then
        f.write(textutils.serialize(out))
        f.close()
    end
end

local function loadRunways()
    runways = {}
    for _, r in ipairs(RUNWAYS) do
        local c = {}
        for k, v in pairs(r) do c[k] = v end
        c.builtin = true
        if prepRunway(c) then
            runways[#runways + 1] = c
        end
    end
    if fs.exists(RUNWAY.FILE) then
        local f = fs.open(RUNWAY.FILE, "r")
        local list = f and textutils.unserialize(f.readAll())
        if f then f.close() end
        if type(list) == "table" then
            for _, r in ipairs(list) do
                if prepRunway(r) then
                    runways[#runways + 1] = r
                end
            end
        end
    end
    if type(runwayMode) == "number" and not runways[runwayMode] then
        runwayMode = "AUTO"
    end
    activeKey = nil
end


-- =========================================================
-- APPROACH GEOMETRY
-- =========================================================

local function computeApproach(index, dir, pos, heading)
    local r = runways[index]
    local tx, tz, ux, uz
    if dir == 1 then
        tx, tz, ux, uz = r.x1, r.z1, r.ux, r.uz
    else
        tx, tz, ux, uz = r.x2, r.z2, -r.ux, -r.uz
    end
    local nx, nz = -uz, ux

    local rx, rz = pos.x - tx, pos.z - tz
    local along = rx * ux + rz * uz      -- negative = before threshold
    local cross = rx * nx + rz * nz      -- positive = right of centreline
    local dist = sqrt(rx * rx + rz * rz)
    local course = dir == 1 and r.course or (r.course + 180) % 360

    local aim = min(r.len * RUNWAY.AIM_FRACTION, RUNWAY.AIM_MAX)
    local height = pos.y - r.y
    local toAim = aim - along

    local gsAngle, gsDev = nil, nil
    if toAim > 1 then
        gsAngle = deg(atan2(height, toAim))
        gsDev = gsAngle - RUNWAY.GLIDE_SLOPE
    end

    local locDev = deg(atan2(cross, max(r.len - along, 1)))
    local hdgDiff = angleDiff(heading, course)

    return {
        index = index,
        key = index .. ":" .. dir,
        r = r,
        dir = dir,
        tx = tx, tz = tz,
        ux = ux, uz = uz,
        nx = nx, nz = nz,
        along = along,
        cross = cross,
        dist = dist,
        course = course,
        ident = runwayIdent(course),
        height = height,
        aim = aim,
        toAim = toAim,
        gsAngle = gsAngle,
        gsDev = gsDev,
        locDev = locDev,
        hdgDiff = hdgDiff,
    }
end

local function approachScore(a)
    if a.along > a.r.len then
        return nil -- past the far end
    end
    if a.dist > RUNWAY.APPROACH_RANGE + a.r.len then
        return nil
    end
    if math.abs(a.hdgDiff) > 100 then
        return nil
    end
    return a.dist + math.abs(a.hdgDiff) * 15 + math.abs(a.cross) * 2
end

local function selectApproach(pos, heading)
    if #runways == 0 then
        activeKey = nil
        return nil
    end

    local best, bestScore, current, currentScore = nil, math.huge, nil, nil

    local first, last = 1, #runways
    if type(runwayMode) == "number" then
        first, last = runwayMode, runwayMode
    end

    for i = first, last do
        for dir = 1, 2 do
            local a = computeApproach(i, dir, pos, heading)
            local s = approachScore(a)
            if s then
                if s < bestScore then
                    best, bestScore = a, s
                end
                if a.key == activeKey then
                    current, currentScore = a, s
                end
            end
        end
    end

    -- Hysteresis: keep the current one unless clearly worse.
    if current and currentScore <= bestScore * 1.25 + 50 then
        best = current
    end

    -- Forced runway but not lined up: pick the end that matches heading.
    if not best and type(runwayMode) == "number" then
        local a1 = computeApproach(runwayMode, 1, pos, heading)
        local a2 = computeApproach(runwayMode, 2, pos, heading)
        best = math.abs(a1.hdgDiff) <= math.abs(a2.hdgDiff) and a1 or a2
    end

    if best then
        best.guidance = best.along < 0
            and math.abs(best.hdgDiff) < RUNWAY.GUIDANCE_ALIGN
            and best.dist <= RUNWAY.APPROACH_RANGE
        activeKey = best.key
    else
        activeKey = nil
    end

    return best
end


-- =========================================================
-- GPU PRIMITIVES (0-based pixel coordinates)
-- =========================================================

local gfx = { W = 0, H = 0 }

-- Glyph widths of Tom's default "ascii" font, chars 32..126.
local FONT_W = "11455552444515155555555555114545655555555355555555555555555353552555554551542555555535555554146"

function gfx.textWidth(s, size)
    size = size or 1
    local total = 0
    for i = 1, #s do
        local b = s:byte(i)
        local w = 5
        if b > 32 and b <= 126 then
            w = tonumber(FONT_W:sub(b - 31, b - 31)) or 5
        end
        total = total + (w + 1) * size
    end
    return total
end

function gfx.rect(x, y, w, h, col)
    local x0 = max(0, floor(x + 0.5))
    local y0 = max(0, floor(y + 0.5))
    local x1 = min(gfx.W, floor(x + w + 0.5))
    local y1 = min(gfx.H, floor(y + h + 0.5))
    if x1 > x0 and y1 > y0 then
        gpu.filledRectangle(x0 + 1, y0 + 1, x1 - x0, y1 - y0, col)
    end
end

function gfx.frame(x, y, w, h, col)
    gfx.rect(x, y, w, 1, col)
    gfx.rect(x, y + h - 1, w, 1, col)
    gfx.rect(x, y, 1, h, col)
    gfx.rect(x + w - 1, y, 1, h, col)
end

-- Liang-Barsky clip to clip = {x0, y0, x1, y1} (defaults to screen).
function gfx.line(x1, y1, x2, y2, col, clip)
    local cx0, cy0, cx1, cy1
    if clip then
        cx0, cy0, cx1, cy1 = max(0, clip[1]), max(0, clip[2]), min(gfx.W - 1, clip[3]), min(gfx.H - 1, clip[4])
    else
        cx0, cy0, cx1, cy1 = 0, 0, gfx.W - 1, gfx.H - 1
    end
    local dx, dy = x2 - x1, y2 - y1
    local t0, t1 = 0, 1
    local p = { -dx, dx, -dy, dy }
    local q = { x1 - cx0, cx1 - x1, y1 - cy0, cy1 - y1 }
    for i = 1, 4 do
        if p[i] == 0 then
            if q[i] < 0 then return end
        else
            local t = q[i] / p[i]
            if p[i] < 0 then
                if t > t1 then return end
                if t > t0 then t0 = t end
            else
                if t < t0 then return end
                if t < t1 then t1 = t end
            end
        end
    end
    local ax, ay = round(x1 + dx * t0), round(y1 + dy * t0)
    local bx, by = round(x1 + dx * t1), round(y1 + dy * t1)
    ax, bx = clamp(ax, cx0, cx1), clamp(bx, cx0, cx1)
    ay, by = clamp(ay, cy0, cy1), clamp(by, cy0, cy1)
    gpu.line(ax + 1, ay + 1, bx + 1, by + 1, col)
end

-- Line with a dark drop shadow (readable over the scene).
function gfx.sline(x1, y1, x2, y2, col, clip)
    gfx.line(x1 + 1, y1 + 1, x2 + 1, y2 + 1, COL.shadow, clip)
    gfx.line(x1, y1, x2, y2, col, clip)
end

-- Fill a small convex polygon {x1,y1,x2,y2,...} with 1px spans.
function gfx.fillPoly(pts, col)
    local n = #pts
    local ymin, ymax = math.huge, -math.huge
    for i = 2, n, 2 do
        ymin = min(ymin, pts[i])
        ymax = max(ymax, pts[i])
    end
    for y = ceil(ymin - 0.5), floor(ymax - 0.5) do
        local yc = y + 0.5
        local xa, xb = math.huge, -math.huge
        local j = n - 1
        for i = 1, n, 2 do
            local xi, yi, xj, yj = pts[i], pts[i + 1], pts[j], pts[j + 1]
            if (yi <= yc and yj > yc) or (yj <= yc and yi > yc) then
                local x = xi + (yc - yi) * (xj - xi) / (yj - yi)
                xa = min(xa, x)
                xb = max(xb, x)
            end
            j = i
        end
        if xb >= xa then
            gfx.rect(xa, y, xb - xa + 0.5, 1, col)
        end
    end
end

function gfx.text(x, y, s, col, size, shadow)
    size = size or 1
    s = tostring(s)
    local h = 8 * size
    x, y = floor(x + 0.5), floor(y + 0.5)
    if x < 0 or y < 0 or y + h > gfx.H then
        return
    end
    while #s > 0 and x + gfx.textWidth(s, size) > gfx.W do
        s = s:sub(1, -2)
    end
    if #s == 0 then
        return
    end
    if shadow and y + 1 + h <= gfx.H and x + 1 + gfx.textWidth(s, size) <= gfx.W then
        pcall(gpu.drawText, x + 2, y + 2, s, COL.shadow, -1, size)
    end
    pcall(gpu.drawText, x + 1, y + 1, s, col, -1, size)
end

function gfx.textC(cx, y, s, col, size, shadow)
    gfx.text(cx - gfx.textWidth(s, size or 1) / 2, y, s, col, size, shadow)
end

function gfx.textR(rx, y, s, col, size, shadow)
    gfx.text(rx - gfx.textWidth(s, size or 1), y, s, col, size, shadow)
end


-- =========================================================
-- LAYOUT
-- =========================================================

local L = {}
local gl = nil
local glW, glH = 0, 0

-- Most functions live in one table: CC's Lua counts every
-- top-level local against each function's 200-local limit.
local hud = {}

function hud.computeLayout()
    local w, h = gpu.getSize()
    gfx.W, gfx.H = w, h

    local ts = DISPLAY.TEXT_SIZE or ((h >= 260 and w >= 360) and 2 or 1)
    L.ts = ts
    L.ch = 8 * ts

    L.infoH = L.ch + 5
    L.vw = w
    L.vh = h - L.infoH

    L.tapes = w >= 150 and L.vh >= 90
    if L.tapes then
        L.spdW = 26 * ts + 2
        L.altW = 38 * ts + 2
        L.vsiW = 10 * ts + 2
        L.spdX = 0
        L.vsiX = w - L.vsiW
        L.altX = L.vsiX - L.altW
    else
        L.spdW, L.altW, L.vsiW = 0, 0, 0
        L.spdX = 0
        L.altX = w
        L.vsiX = w
    end

    L.innerX0 = L.spdX + L.spdW
    L.innerX1 = L.altX
    L.innerW = L.innerX1 - L.innerX0

    L.hdgH = L.ch + 8
    L.hdgY = L.vh - L.hdgH

    L.tapeTop = L.ch + 6
    L.tapeBot = L.hdgY - 3

    L.cx = (L.innerX0 + L.innerX1) / 2
    L.cy = floor((L.tapeTop + L.tapeBot) / 2)

    L.f = (L.vh / 2) / math.tan(rad(DISPLAY.FOV / 2))

    L.bankR = max(10, min(L.cy - 7 * ts - 3, L.innerW * 0.30))
    L.ladderClip = {
        floor(L.cx - L.innerW * 0.36), floor(L.cy - L.bankR + 5 * ts),
        ceil(L.cx + L.innerW * 0.36), L.hdgY - L.ch - 7,
    }
    L.viewClip = { 0, 0, L.vw - 1, L.vh - 1 }
    L.innerClip = { L.innerX0, 0, L.innerX1 - 1, L.vh - 1 }

    L.annY = L.cy - L.bankR * 0.55
    L.locY = L.hdgY - L.ch - 8 - 3 * ts

    -- 3D window: one pixel wider than the screen because the
    -- rasterizer never fills the last column of its window.
    local ww, wh = L.vw + 1, L.vh
    if not gl or ww ~= glW or wh ~= glH then
        gl = gpu.createWindow3D(1, 1, ww, wh)
        gl.glFrustum(90, 0.1, 1000)
        gl.glDirLight(0, 0, -1)
        glW, glH = ww, wh
    end
end


-- =========================================================
-- 3D PIPELINE
-- =========================================================
--
-- Projection is done here in Lua (the GPU's own near-plane
-- clipping misbehaves), then every polygon is sent to the GPU
-- as a flat, camera-facing triangle fan. Each polygon gets a
-- slightly nearer depth, so later polygons draw on top.

local cam = {}
local NEAR = 0.3
local glDepth = 200

function hud.buildCamera(pos, hdg, pitch, bank)
    local h, p, b = rad(hdg), rad(pitch), rad(bank)
    local ch, sh = cos(h), sin(h)
    local cp, sp = cos(p), sin(p)
    local cb, sb = cos(b), sin(b)

    cam.px, cam.py, cam.pz = pos.x, pos.y + DISPLAY.EYE_HEIGHT, pos.z

    -- forward, level right, level up (before bank)
    local fx, fy, fz = sh * cp, sp, -ch * cp
    local r0x, r0y, r0z = ch, 0, sh
    local u0x, u0y, u0z = -sh * sp, cp, ch * sp

    cam.fx, cam.fy, cam.fz = fx, fy, fz
    cam.rx, cam.ry, cam.rz = r0x * cb - u0x * sb, r0y * cb - u0y * sb, r0z * cb - u0z * sb
    cam.ux, cam.uy, cam.uz = u0x * cb + r0x * sb, u0y * cb + r0y * sb, u0z * cb + r0z * sb

    -- level heading vectors (pitch ladder)
    cam.hfx, cam.hfz = sh, -ch
    cam.hrx, cam.hrz = ch, sh

    cam.f, cam.cx, cam.cy = L.f, L.cx, L.cy
end

function hud.toCam(x, y, z)
    local dx, dy, dz = x - cam.px, y - cam.py, z - cam.pz
    return dx * cam.rx + dy * cam.ry + dz * cam.rz,
           dx * cam.ux + dy * cam.uy + dz * cam.uz,
           dx * cam.fx + dy * cam.fy + dz * cam.fz
end

function hud.project(x, y, z)
    return cam.cx + cam.f * x / z, cam.cy - cam.f * y / z
end

-- World direction -> screen (points at infinity), nil if behind.
function hud.projectDir(dx, dy, dz)
    local z = dx * cam.fx + dy * cam.fy + dz * cam.fz
    if z <= 1e-3 then
        return nil
    end
    local x = dx * cam.rx + dy * cam.ry + dz * cam.rz
    local y = dx * cam.ux + dy * cam.uy + dz * cam.uz
    return hud.project(x, y, z)
end

function hud.worldToScreen(x, y, z)
    local cx, cy, cz = hud.toCam(x, y, z)
    if cz < NEAR then
        return nil
    end
    local sx, sy = hud.project(cx, cy, cz)
    return sx, sy, cz
end

-- Keep the part of polygon pts {x,y,...} where a*x + b*y + c >= 0.
function hud.clipHalf(pts, a, b, c)
    local out = {}
    local n = #pts
    if n < 6 then
        return out
    end
    local px, py = pts[n - 1], pts[n]
    local pd = a * px + b * py + c
    for i = 1, n, 2 do
        local x, y = pts[i], pts[i + 1]
        local d = a * x + b * y + c
        if d >= 0 then
            if pd < 0 then
                local t = pd / (pd - d)
                out[#out + 1] = px + (x - px) * t
                out[#out + 1] = py + (y - py) * t
            end
            out[#out + 1] = x
            out[#out + 1] = y
        elseif pd >= 0 then
            local t = pd / (pd - d)
            out[#out + 1] = px + (x - px) * t
            out[#out + 1] = py + (y - py) * t
        end
        px, py, pd = x, y, d
    end
    return out
end

function hud.clipToView(pts)
    local W, H = glW, glH
    local inside = true
    for i = 1, #pts, 2 do
        local x, y = pts[i], pts[i + 1]
        if x < 0 or x > W or y < 0 or y > H then
            inside = false
            break
        end
    end
    if inside then
        return pts
    end
    pts = hud.clipHalf(pts, 1, 0, 0)
    pts = hud.clipHalf(pts, -1, 0, W)
    pts = hud.clipHalf(pts, 0, 1, 0)
    pts = hud.clipHalf(pts, 0, -1, H)
    return pts
end

function hud.emitTri(x1, y1, x2, y2, x3, y3, z, kx, ky)
    local cr = (x2 - x1) * (y3 - y1) - (y2 - y1) * (x3 - x1)
    if cr > 0 then
        x2, y2, x3, y3 = x3, y3, x2, y2
    elseif cr == 0 then
        return
    end
    gl.glVertex((x1 * kx - 1) * z * glW / glH, (y1 * ky - 1) * z, z)
    gl.glVertex((x2 * kx - 1) * z * glW / glH, (y2 * ky - 1) * z, z)
    gl.glVertex((x3 * kx - 1) * z * glW / glH, (y3 * ky - 1) * z, z)
end

-- Screen-space polygon (already in view) -> GPU.
function hud.emitPoly(pts, col)
    local n = #pts / 2
    if n < 3 then
        return
    end
    glDepth = glDepth - 0.01
    local z = glDepth
    local kx, ky = 2 / glW, 2 / glH
    gl.glColor(col[1], col[2], col[3])
    for i = 2, n - 1 do
        hud.emitTri(pts[1], pts[2], pts[2 * i - 1], pts[2 * i], pts[2 * i + 1], pts[2 * i + 2], z, kx, ky)
    end
end

-- World polygon {x,y,z, x,y,z, ...} -> near clip -> project -> view clip -> GPU.
function hud.poly3D(world, col)
    local c = {}
    for i = 1, #world, 3 do
        local x, y, z = hud.toCam(world[i], world[i + 1], world[i + 2])
        c[#c + 1] = x
        c[#c + 1] = y
        c[#c + 1] = z
    end

    local n = #c
    local clipped = {}
    local px, py, pz = c[n - 2], c[n - 1], c[n]
    for i = 1, n, 3 do
        local x, y, z = c[i], c[i + 1], c[i + 2]
        local inCur, inPrev = z >= NEAR, pz >= NEAR
        if inCur ~= inPrev then
            local t = (NEAR - pz) / (z - pz)
            clipped[#clipped + 1] = px + (x - px) * t
            clipped[#clipped + 1] = py + (y - py) * t
            clipped[#clipped + 1] = NEAR
        end
        if inCur then
            clipped[#clipped + 1] = x
            clipped[#clipped + 1] = y
            clipped[#clipped + 1] = z
        end
        px, py, pz = x, y, z
    end
    if #clipped < 9 then
        return
    end

    local scr = {}
    for i = 1, #clipped, 3 do
        local sx, sy = hud.project(clipped[i], clipped[i + 1], clipped[i + 2])
        scr[#scr + 1] = sx
        scr[#scr + 1] = sy
    end
    hud.emitPoly(hud.clipToView(scr), col)
end

-- World line -> near clip -> 2D line (drawn on the GPU directly).
function hud.line3D(ax, ay, az, bx, by, bz, col, clip, shadow)
    local x1, y1, z1 = hud.toCam(ax, ay, az)
    local x2, y2, z2 = hud.toCam(bx, by, bz)
    if z1 < NEAR and z2 < NEAR then
        return
    end
    if z1 < NEAR then
        local t = (NEAR - z1) / (z2 - z1)
        x1, y1, z1 = x1 + (x2 - x1) * t, y1 + (y2 - y1) * t, NEAR
    elseif z2 < NEAR then
        local t = (NEAR - z2) / (z1 - z2)
        x2, y2, z2 = x2 + (x1 - x2) * t, y2 + (y1 - y2) * t, NEAR
    end
    local sx1, sy1 = hud.project(x1, y1, z1)
    local sx2, sy2 = hud.project(x2, y2, z2)
    if shadow then
        gfx.sline(sx1, sy1, sx2, sy2, col, clip)
    else
        gfx.line(sx1, sy1, sx2, sy2, col, clip)
    end
end

-- Horizon function g(px,py) = A*px + B*py + C  (> 0 above horizon)
function hud.horizonCoeffs()
    local f = cam.f
    local A = cam.ry / f
    local B = -cam.uy / f
    local C = cam.fy - cam.ry * cam.cx / f + cam.uy * cam.cy / f
    return A, B, C
end


-- =========================================================
-- SCENE: SKY, GROUND, GRID, RUNWAYS
-- =========================================================

function hud.bandColor(stops, i)
    local a, b = stops[i], stops[i + 1] or stops[i]
    return { (a[2] + b[2]) / 2, (a[3] + b[3]) / 2, (a[4] + b[4]) / 2 }
end

function hud.drawSkyGround()
    local A, B, C = hud.horizonCoeffs()
    local W, H = glW, glH
    local rectPts = { 0, 0, W, 0, W, H, 0, H }

    -- Sky bands: between k[i] and k[i+1]
    for i = 1, #SKY_STOPS do
        local kLo = SKY_STOPS[i][1]
        local kHi = SKY_STOPS[i + 1] and SKY_STOPS[i + 1][1]
        local p = hud.clipHalf(rectPts, A, B, C - kLo)
        if kHi then
            p = hud.clipHalf(p, -A, -B, kHi - C)
        end
        hud.emitPoly(p, hud.bandColor(SKY_STOPS, i))
    end

    -- Ground bands: between k[i] (closer to horizon) and k[i+1]
    for i = 1, #GROUND_STOPS do
        local kHi = GROUND_STOPS[i][1]
        local kLo = GROUND_STOPS[i + 1] and GROUND_STOPS[i + 1][1]
        local p = hud.clipHalf(rectPts, -A, -B, kHi - C)
        if kLo then
            p = hud.clipHalf(p, A, B, C - kLo)
        end
        hud.emitPoly(p, hud.bandColor(GROUND_STOPS, i))
    end
end

function hud.drawHorizonLine()
    local A, B, C = hud.horizonCoeffs()
    local n2 = A * A + B * B
    if n2 < 1e-12 then
        return
    end
    local cx, cy = cam.cx, cam.cy
    local d = (A * cx + B * cy + C) / n2
    local px, py = cx - A * d, cy - B * d
    local n = sqrt(n2)
    local tx, ty = -B / n, A / n
    local big = gfx.W * 4
    gfx.line(px - tx * big, py - ty * big, px + tx * big, py + ty * big, COL.white, L.viewClip)
end

-- Point on runway: along a from start, lateral l (right +).
function hud.rwPoint(r, a, l)
    return r.x1 + r.ux * a + r.nx * l, r.z1 + r.uz * a + r.nz * l
end

function hud.rwQuad(r, a0, a1, l0, l1, col, y)
    local x1, z1 = hud.rwPoint(r, a0, l0)
    local x2, z2 = hud.rwPoint(r, a1, l0)
    local x3, z3 = hud.rwPoint(r, a1, l1)
    local x4, z4 = hud.rwPoint(r, a0, l1)
    hud.poly3D({ x1, y, z1, x2, y, z2, x3, y, z3, x4, y, z4 }, col)
end

function hud.runwayDistance(r)
    -- distance from camera to the runway rectangle (horizontal)
    local rx, rz = cam.px - r.x1, cam.pz - r.z1
    local a = clamp(rx * r.ux + rz * r.uz, 0, r.len)
    local l = clamp(rx * r.nx + rz * r.nz, -r.width / 2, r.width / 2)
    local x, z = hud.rwPoint(r, a, l)
    return sqrt((cam.px - x) ^ 2 + (cam.pz - z) ^ 2)
end

function hud.drawRunway3D(r, dist)
    local y = r.y
    local hw = r.width / 2
    local len = r.len

    hud.rwQuad(r, 0, len, -hw, hw, ASPHALT, y)

    if dist > RUNWAY.MARKING_RANGE then
        return
    end

    local my = y
    local thLen = clamp(len * 0.06, 3, 15)
    local thStart = 1.5

    -- Threshold "piano keys" at both ends
    local nb = r.width >= 7 and 8 or 4
    local usable = r.width * 0.84
    local slot = usable / nb
    local barW = slot * 0.62
    for i = 1, nb do
        local lc = -usable / 2 + slot * (i - 0.5)
        hud.rwQuad(r, thStart, thStart + thLen, lc - barW / 2, lc + barW / 2, MARKING, my)
        hud.rwQuad(r, len - thStart - thLen, len - thStart, lc - barW / 2, lc + barW / 2, MARKING, my)
    end

    -- Aiming points at both ends
    local aim = min(len * RUNWAY.AIM_FRACTION, RUNWAY.AIM_MAX)
    local aimLen = clamp(len * 0.06, 3, 14)
    local aimW = max(0.6, r.width * 0.1)
    local aimL = r.width * 0.28
    for _, a in ipairs({ aim, len - aim - aimLen }) do
        hud.rwQuad(r, a, a + aimLen, -aimL - aimW / 2, -aimL + aimW / 2, MARKING, my)
        hud.rwQuad(r, a, a + aimLen, aimL - aimW / 2, aimL + aimW / 2, MARKING, my)
    end

    -- Centreline dashes
    local dash = clamp(len * 0.04, 3, 10)
    local gap = dash * 0.75
    local cw = max(0.35, r.width * 0.05)
    local a = thStart + thLen + 4
    local stop = len - thStart - thLen - 4
    while a + dash <= stop do
        hud.rwQuad(r, a, a + dash, -cw, cw, MARKING, my)
        a = a + dash + gap
    end
end

function hud.drawRunway2D(r, appr)
    local y = r.y
    local hw = r.width / 2
    local clip = L.viewClip

    -- Edge lines (keeps far runways visible)
    local ax, az = hud.rwPoint(r, 0, -hw)
    local bx, bz = hud.rwPoint(r, r.len, -hw)
    local cx, cz = hud.rwPoint(r, r.len, hw)
    local dx, dz = hud.rwPoint(r, 0, hw)
    hud.line3D(ax, y, az, bx, y, bz, COL.rwyEdge, clip)
    hud.line3D(dx, y, dz, cx, y, cz, COL.rwyEdge, clip)
    hud.line3D(ax, y, az, dx, y, dz, COL.rwyEdge, clip)
    hud.line3D(bx, y, bz, cx, y, cz, COL.rwyEdge, clip)

    if not appr or appr.r ~= r then
        return
    end

    -- Extended centreline (dashed, magenta) out from the threshold
    local ext = RUNWAY.EXTENDED_CENTERLINE
    local s = 8
    while s < ext do
        local e = min(s + 24, ext)
        hud.line3D(appr.tx - appr.ux * s, y, appr.tz - appr.uz * s,
               appr.tx - appr.ux * e, y, appr.tz - appr.uz * e,
               COL.magenta, clip)
        s = s + 48
    end

    -- Runway number at the active threshold
    local thLen = clamp(r.len * 0.06, 3, 15)
    local nx, nz = appr.tx + appr.ux * (thLen + 5), appr.tz + appr.uz * (thLen + 5)
    local lx, ly = hud.worldToScreen(nx - appr.nx * hw, y, nz - appr.nz * hw)
    local rx, ry = hud.worldToScreen(nx + appr.nx * hw, y, nz + appr.nz * hw)
    if lx and rx then
        local wpx = sqrt((rx - lx) ^ 2 + (ry - ly) ^ 2)
        local size = wpx > 60 * L.ts and 2 * L.ts or L.ts
        if wpx > gfx.textWidth(appr.ident, size) + 4 then
            local mx, my = (lx + rx) / 2, (ly + ry) / 2
            if my > 0 and my < L.vh - 8 * size then
                gfx.textC(mx, my - 4 * size, appr.ident, COL.white, size, false)
            end
        end
    end

    -- PAPI: 4 lights on the left at the aiming point
    if RUNWAY.PAPI and appr.along < appr.aim then
        local gs = RUNWAY.GLIDE_SLOPE
        local thresholds = { gs + 0.5, gs + 0.17, gs - 0.17, gs - 0.5 }
        local base = hw + 3
        for i = 1, 4 do
            local l = -(base + (i - 1) * 2.5)
            local px = appr.tx + appr.ux * appr.aim + appr.nx * l
            local pz = appr.tz + appr.uz * appr.aim + appr.nz * l
            local sx, sy, sz = hud.worldToScreen(px, y + 0.5, pz)
            if sx then
                local hd = sqrt((cam.px - px) ^ 2 + (cam.pz - pz) ^ 2)
                local ang = deg(atan2(cam.py - y, max(hd, 0.1)))
                local col = ang > thresholds[i] and COL.papiWhite or COL.papiRed
                local size = clamp(cam.f * 1.2 / sz, 2, 4 * L.ts)
                if sy < L.vh then
                    gfx.rect(sx - size / 2, sy - size / 2, size, size, col)
                end
            end
        end
    end
end

-- Remove the part of a world segment inside runway rectangles
-- (so the ground grid doesn't draw over runways).
function hud.subtractRunway(segs, r)
    local out = {}
    local hw = r.width / 2 + 0.5
    for _, s in ipairs(segs) do
        local ax, az, bx, bz = s[1], s[2], s[3], s[4]
        -- runway-local coordinates
        local a0 = (ax - r.x1) * r.ux + (az - r.z1) * r.uz
        local l0 = (ax - r.x1) * r.nx + (az - r.z1) * r.nz
        local a1 = (bx - r.x1) * r.ux + (bz - r.z1) * r.uz
        local l1 = (bx - r.x1) * r.nx + (bz - r.z1) * r.nz
        local da, dl = a1 - a0, l1 - l0
        local t0, t1 = 0, 1
        local inside = true
        local p = { -da, da, -dl, dl }
        local q = { a0 + 0.5, r.len + 0.5 - a0, l0 + hw, hw - l0 }
        for i = 1, 4 do
            if p[i] == 0 then
                if q[i] < 0 then inside = false break end
            else
                local t = q[i] / p[i]
                if p[i] < 0 then
                    if t > t1 then inside = false break end
                    if t > t0 then t0 = t end
                else
                    if t < t0 then inside = false break end
                    if t < t1 then t1 = t end
                end
            end
        end
        if not inside or t0 >= t1 then
            out[#out + 1] = s
        else
            local dx, dz = bx - ax, bz - az
            if t0 > 0 then
                out[#out + 1] = { ax, az, ax + dx * t0, az + dz * t0 }
            end
            if t1 < 1 then
                out[#out + 1] = { ax + dx * t1, az + dz * t1, bx, bz }
            end
        end
    end
    return out
end

function hud.drawGrid(groundY, nearRunways)
    local sp = DISPLAY.GRID_SPACING
    local range = DISPLAY.GRID_RANGE
    local height = cam.py - groundY
    if height < -2 then
        return
    end
    local n = floor(range / sp)
    local gx0 = floor(cam.px / sp + 0.5) * sp
    local gz0 = floor(cam.pz / sp + 0.5) * sp
    local clip = L.viewClip

    local function drawSeg(ax, az, bx, bz)
        local segs = { { ax, az, bx, bz } }
        for _, r in ipairs(nearRunways) do
            segs = hud.subtractRunway(segs, r)
        end
        for _, s in ipairs(segs) do
            hud.line3D(s[1], groundY, s[2], s[3], groundY, s[4], COL.grid, clip)
        end
    end

    for i = -n, n do
        local x = gx0 + i * sp
        drawSeg(x, gz0 - range, x, gz0 + range)
        local z = gz0 + i * sp
        drawSeg(gx0 - range, z, gx0 + range, z)
    end
end


-- Hypsometric colours by block height: { y, r, g, b }
local TERRAIN_COLORS = {
    { 55, 92, 130, 70 },
    { 70, 98, 140, 66 },
    { 95, 118, 142, 74 },
    { 125, 140, 132, 92 },
    { 155, 132, 124, 112 },
    { 185, 150, 148, 146 },
    { 210, 236, 238, 242 },
}
local WATER_COLOR = { 52, 104, 170 }
local FOREST_COLOR = { 50, 92, 44 }
local TERRAIN_HAZE = { GROUND_STOPS[1][2], GROUND_STOPS[1][3], GROUND_STOPS[1][4] }
local SUN = { -0.45, 0.78, 0.43 }

function hud.terrainColor(h, class)
    if class == 2 then
        return WATER_COLOR[1], WATER_COLOR[2], WATER_COLOR[3]
    elseif class == 1 then
        return FOREST_COLOR[1], FOREST_COLOR[2], FOREST_COLOR[3]
    end
    local y = h - terrain.offset
    local stops = TERRAIN_COLORS
    if y <= stops[1][1] then
        return stops[1][2], stops[1][3], stops[1][4]
    end
    for i = 2, #stops do
        local b = stops[i]
        if y <= b[1] then
            local a = stops[i - 1]
            local t = (y - a[1]) / (b[1] - a[1])
            return a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, a[4] + (b[4] - a[4]) * t
        end
    end
    local l = stops[#stops]
    return l[2], l[3], l[4]
end

-- Shared scratch state for the terrain mesh (kept in one table so
-- CC's Lua doesn't run out of local variable slots).
local TM = {
    vx = {}, vz = {}, vh = {}, czs = {}, sxs = {}, sys = {},
    sa = {}, ca = {}, dist = {}, col = { 0, 0, 0 },
}

-- Build the vertex grid: heights, camera coords, screen coords.
function hud.terrainVertices(data)
    local C, R = TERRAIN.COLUMNS, TERRAIN.RINGS
    local diag = sqrt((L.vw / 2) ^ 2 + (L.vh / 2) ^ 2)
    local half = deg(math.atan(diag / cam.f)) + 6
    local ap = math.abs(data.pitch)
    if ap > 15 then
        half = half + (ap - 15) * 3
    end
    half = min(half, 180)
    TM.C, TM.R, TM.half, TM.step, TM.hdg = C, R, half, 2 * half / C, data.heading

    -- Start the fan further out when high up: spend rings where you can see.
    local agl = cam.py - (terrain.heightAt(cam.px, cam.pz) or cam.py)
    local near = clamp(agl * 0.5, TERRAIN.NEAR_RING, 200)
    local ratio = (TERRAIN.VIEW_RANGE / near) ^ (1 / (R - 1))
    TM.ratio = ratio
    for i = 1, R do
        TM.dist[i] = near * ratio ^ (i - 1)
    end

    for j = 0, C do
        local a = rad(TM.hdg - half + j * TM.step)
        TM.sa[j], TM.ca[j] = sin(a), cos(a)
    end

    local cs = terrain.cell
    for i = 1, R do
        local d = TM.dist[i]
        local spacing = max(d * (ratio - 1), d * rad(TM.step))
        local k = clamp(floor(math.log(spacing * 0.7 / cs) / math.log(2)), 0, 6)
        for j = 0, C do
            local id = i * (C + 1) + j
            local x, z = cam.px + TM.sa[j] * d, cam.pz - TM.ca[j] * d
            local h = terrain.sample(x, z, k)
            TM.vx[id], TM.vz[id], TM.vh[id] = x, z, h
            TM.sxs[id] = nil
            if h then
                local px, py, pz = hud.toCam(x, h, z)
                TM.czs[id] = pz
                if pz >= NEAR then
                    TM.sxs[id], TM.sys[id] = hud.project(px, py, pz)
                end
            end
        end
    end
end

-- Screen polygon for quad (a,b,c,d), false if hidden, nil if it needs near clipping.
function hud.terrainQuadScreen(a, b, c, d)
    local sxs, sys, czs = TM.sxs, TM.sys, TM.czs
    if czs[a] < NEAR and czs[b] < NEAR and czs[c] < NEAR and czs[d] < NEAR then
        return false
    end
    if not (sxs[a] and sxs[b] and sxs[c] and sxs[d]) then
        return nil
    end
    local W, H = glW, glH
    local ax, ay, bx, by = sxs[a], sys[a], sxs[b], sys[b]
    local cx, cy, dx, dy = sxs[c], sys[c], sxs[d], sys[d]
    if (ax < 0 and bx < 0 and cx < 0 and dx < 0) or (ax > W and bx > W and cx > W and dx > W)
        or (ay < 0 and by < 0 and cy < 0 and dy < 0) or (ay > H and by > H and cy > H and dy > H) then
        return false
    end
    -- back-facing slope (hidden behind its own front side)
    local area = (ax * by - bx * ay) + (bx * cy - cx * by) + (cx * dy - dx * cy) + (dx * ay - ax * dy)
    if area > 0 then
        return false
    end
    return hud.clipToView({ ax, ay, bx, by, cx, cy, dx, dy })
end

-- Colour for quad (a,b,c,d) in ring band i, column j.
function hud.terrainQuadColor(i, j, a, b, c, d, fog, tawsColor)
    local vh, dist = TM.vh, TM.dist
    local ha, hb, hc, hd = vh[a], vh[b], vh[c], vh[d]
    local dMid = (dist[i] + dist[i + 1]) / 2
    local ma = rad(TM.hdg - TM.half + (j + 0.5) * TM.step)
    local smx, smz = sin(ma), cos(ma)
    local class = terrain.classAt(cam.px + smx * dMid, cam.pz - smz * dMid)
    local r, g, bl = hud.terrainColor((ha + hb + hc + hd) / 4, class)

    -- slope shading
    local dhr = ((hc + hd) - (ha + hb)) / 2 / (dist[i + 1] - dist[i])
    local dht = ((hb + hc) - (ha + hd)) / 2 / max(1, dMid * rad(TM.step))
    local nx = -dhr * smx - dht * smz
    local nz = dhr * smz - dht * smx
    local nl = sqrt(nx * nx + 1 + nz * nz)
    local light = 1
    if class ~= 2 then
        light = 0.62 + 0.55 * max(0, (nx * SUN[1] + SUN[2] + nz * SUN[3]) / nl)
    end
    r, g, bl = r * light, g * light, bl * light

    -- terrain near/above the aircraft
    if tawsColor then
        local hMax = max(ha, hb, hc, hd)
        local alt = cam.py - DISPLAY.EYE_HEIGHT
        if hMax > alt - TERRAIN.RED_BELOW then
            r, g, bl = r * 0.4 + 138, g * 0.4 + 24, bl * 0.4 + 18
        elseif hMax > alt - TERRAIN.AMBER_BELOW then
            r, g, bl = r * 0.5 + 117, g * 0.5 + 85, bl * 0.5 + 10
        end
    end

    local col = TM.col
    col[1] = clamp(floor(r + (TERRAIN_HAZE[1] - r) * fog), 0, 255)
    col[2] = clamp(floor(g + (TERRAIN_HAZE[2] - g) * fog), 0, 255)
    col[3] = clamp(floor(bl + (TERRAIN_HAZE[3] - bl) * fog), 0, 255)
    return col
end

-- Fan of quads ahead of the camera, rings spaced geometrically so
-- every ring is roughly the same size on screen. Drawn far -> near
-- (painter's order); runways are slotted in at their distance.
function hud.drawTerrain3D(data, visible, tawsColor)
    hud.terrainVertices(data)
    local C, R = TM.C, TM.R
    local vx, vz, vh, dist = TM.vx, TM.vz, TM.vh, TM.dist
    local rk = 1

    for i = R - 1, 1, -1 do
        local fog = clamp((((dist[i] + dist[i + 1]) / 2) / TERRAIN.VIEW_RANGE) ^ 1.15, 0, 1) * 0.9
        for j = 0, C - 1 do
            local a = i * (C + 1) + j
            local b, c, d = a + 1, a + C + 2, a + C + 1
            if vh[a] and vh[b] and vh[c] and vh[d] then
                local pts = hud.terrainQuadScreen(a, b, c, d)
                if pts ~= false then
                    local col = hud.terrainQuadColor(i, j, a, b, c, d, fog, tawsColor)
                    if pts then
                        hud.emitPoly(pts, col)
                    else
                        hud.poly3D({ vx[a], vh[a], vz[a], vx[b], vh[b], vz[b],
                                 vx[c], vh[c], vz[c], vx[d], vh[d], vz[d] }, col)
                    end
                end
            end
        end

        -- runways that lie at this distance or further
        while visible[rk] and visible[rk].d >= dist[i] do
            hud.drawRunway3D(visible[rk].r, visible[rk].d)
            rk = rk + 1
        end
    end
    while visible[rk] do
        hud.drawRunway3D(visible[rk].r, visible[rk].d)
        rk = rk + 1
    end
end


-- =========================================================
-- HUD: ATTITUDE SYMBOLOGY
-- =========================================================

function hud.drawPitchLadder(pitch)
    local ts = L.ts
    local clip = L.ladderClip
    local f = cam.f
    local longHalf = L.innerW * 0.13
    local shortHalf = longHalf * 0.5
    local gap = L.innerW * 0.045
    local lo = floor((pitch - DISPLAY.FOV * 0.7) / 5) * 5
    local hi = ceil((pitch + DISPLAY.FOV * 0.7) / 5) * 5

    for a = lo, hi, 5 do
        if a ~= 0 and a >= -90 and a <= 90 then
            local ca, sa = cos(rad(a)), sin(rad(a))
            local dx, dy, dz = cam.hfx * ca, sa, cam.hfz * ca
            local long = a % 10 == 0
            local half = (long and longHalf or shortHalf) / f
            local g = gap / f

            local lox, loy = hud.projectDir(dx - cam.hrx * half, dy, dz - cam.hrz * half)
            local lix, liy = hud.projectDir(dx - cam.hrx * g, dy, dz - cam.hrz * g)
            local rix, riy = hud.projectDir(dx + cam.hrx * g, dy, dz + cam.hrz * g)
            local rox, roy = hud.projectDir(dx + cam.hrx * half, dy, dz + cam.hrz * half)

            if lox and lix and rix and rox then
                gfx.sline(lox, loy, lix, liy, COL.white, clip)
                gfx.sline(rix, riy, rox, roy, COL.white, clip)

                -- end ticks: point down above horizon, up below it
                local tl = 3 * ts * (a > 0 and 1 or -1)
                local ux, uy = -(roy - loy), (rox - lox)
                local ul = sqrt(ux * ux + uy * uy)
                if ul > 0 then
                    ux, uy = ux / ul * tl, uy / ul * tl
                    gfx.line(lox, loy, lox + ux, loy + uy, COL.white, clip)
                    gfx.line(rox, roy, rox + ux, roy + uy, COL.white, clip)
                end

                if long then
                    local label = tostring(math.abs(a))
                    local lw = gfx.textWidth(label, ts)
                    local ty = loy - 4 * ts
                    if lox - lw - 2 >= clip[1] and ty > clip[2] and ty + 8 * ts < clip[4] then
                        gfx.text(lox - lw - 2, ty, label, COL.white, ts, true)
                    end
                    local ty2 = roy - 4 * ts
                    if rox + lw + 3 <= clip[3] and ty2 > clip[2] and ty2 + 8 * ts < clip[4] then
                        gfx.text(rox + 3, ty2, label, COL.white, ts, true)
                    end
                end
            end
        end
    end
end

function hud.drawAircraftSymbol()
    local ts = L.ts
    local cx, cy = floor(L.cx), floor(L.cy)
    local wing = floor(L.innerW * 0.12)
    local gap = floor(L.innerW * 0.05)
    local t = 2 * ts + 1
    local drop = 3 * ts

    local function bar(x, y, w, h)
        gfx.rect(x - 1, y - 1, w + 2, h + 2, COL.black)
        gfx.rect(x, y, w, h, COL.acYellow)
    end

    -- left wing + drop
    bar(cx - gap - wing, cy - floor(t / 2), wing, t)
    bar(cx - gap - t, cy - floor(t / 2), t, t + drop)
    -- right wing + drop
    bar(cx + gap, cy - floor(t / 2), wing, t)
    bar(cx + gap, cy - floor(t / 2), t, t + drop)
    -- centre dot
    bar(cx - floor(t / 2), cy - floor(t / 2), t, t)
end

function hud.drawFPM(data)
    if data.speed < 1.5 then
        return
    end
    local v = data.velocity
    local sx, sy = hud.projectDir(v.x, v.y, v.z)
    if not sx then
        return
    end
    local ts = L.ts
    local r = 3 * ts + 1
    local clip = L.ladderClip
    if sx < clip[1] or sx > clip[3] or sy < clip[2] or sy > clip[4] then
        return
    end
    local pts = {}
    for i = 0, 8 do
        local a = i * math.pi / 4
        pts[#pts + 1] = { sx + cos(a) * r, sy + sin(a) * r }
    end
    for i = 1, 8 do
        gfx.sline(pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2], COL.green, clip)
    end
    gfx.sline(sx - r, sy, sx - r - 4 * ts, sy, COL.green, clip)
    gfx.sline(sx + r, sy, sx + r + 4 * ts, sy, COL.green, clip)
    gfx.sline(sx, sy - r, sx, sy - r - 3 * ts, COL.green, clip)
end

function hud.drawBankScale(bank)
    local ts = L.ts
    local cx, cy, r = L.cx, L.cy, L.bankR
    local clip = L.innerClip

    local function pt(angleDeg, radius, tang)
        local a = rad(angleDeg)
        tang = tang or 0
        return cx + radius * sin(a) + tang * cos(a), cy - radius * cos(a) + tang * sin(a)
    end

    -- arc
    local prevX, prevY = pt(-60, r)
    for a = -55, 60, 5 do
        local x, y = pt(a, r)
        gfx.sline(prevX, prevY, x, y, COL.white, clip)
        prevX, prevY = x, y
    end

    -- ticks
    for _, a in ipairs({ -60, -45, -30, -20, -10, 10, 20, 30, 45, 60 }) do
        local len = (a % 30 == 0) and 6 * ts or 3 * ts
        local x1, y1 = pt(a, r)
        local x2, y2 = pt(a, r + len)
        gfx.sline(x1, y1, x2, y2, COL.white, clip)
    end

    -- zero index (fixed, pointing down)
    local th = 4 * ts
    local zx1, zy1 = pt(0, r + 1)
    local zx2, zy2 = pt(0, r + 1 + th, -th * 0.7)
    local zx3, zy3 = pt(0, r + 1 + th, th * 0.7)
    gfx.fillPoly({ zx1, zy1, zx2, zy2, zx3, zy3 }, COL.white)

    -- roll pointer (moves with the sky)
    local col = COL.white
    if math.abs(bank) >= BANK_WARNING_ANGLE then
        col = COL.red
    elseif math.abs(bank) >= BANK_WARNING_ANGLE * 0.8 then
        col = COL.amber
    end
    local pa = -bank
    local px1, py1 = pt(pa, r - 1)
    local px2, py2 = pt(pa, r - 1 - th, -th * 0.7)
    local px3, py3 = pt(pa, r - 1 - th, th * 0.7)
    gfx.fillPoly({ px1 + 1, py1 + 1, px2 + 1, py2 + 1, px3 + 1, py3 + 1 }, COL.shadow)
    gfx.fillPoly({ px1, py1, px2, py2, px3, py3 }, col)
end

function hud.diamond(x, y, s, col)
    gfx.fillPoly({ x, y - s - 1, x + s + 1, y, x, y + s + 1, x - s - 1, y }, COL.black)
    gfx.fillPoly({ x, y - s, x + s, y, x, y + s, x - s, y }, col)
end

function hud.drawDeviation(appr)
    if not appr or not appr.guidance then
        return
    end
    local ts = L.ts
    local dot = max(2, ts + 1)

    -- Glideslope (vertical, right side of attitude)
    if appr.gsDev then
        local gx = L.innerX1 - 6 * ts
        local sp = (L.tapeBot - L.tapeTop) * 0.09
        for i = -2, 2 do
            if i ~= 0 then
                gfx.rect(gx - dot / 2 + 1, L.cy + i * sp - dot / 2 + 1, dot, dot, COL.black)
                gfx.rect(gx - dot / 2, L.cy + i * sp - dot / 2, dot, dot, COL.white)
            end
        end
        gfx.rect(gx - 3 * ts, L.cy, 6 * ts, 1, COL.white)
        local d = clamp(appr.gsDev / RUNWAY.GS_FULL_SCALE * 2, -2.3, 2.3)
        hud.diamond(gx, L.cy + d * sp, 3 * ts, COL.magenta)
    end

    -- Localizer (horizontal, above heading tape)
    local ly = L.locY
    local spx = L.innerW * 0.09
    for i = -2, 2 do
        if i ~= 0 then
            gfx.rect(L.cx + i * spx - dot / 2 + 1, ly - dot / 2 + 1, dot, dot, COL.black)
            gfx.rect(L.cx + i * spx - dot / 2, ly - dot / 2, dot, dot, COL.white)
        end
    end
    gfx.rect(L.cx, ly - 3 * ts, 1, 6 * ts, COL.white)
    local d = clamp(-appr.locDev / RUNWAY.LOC_FULL_SCALE * 2, -2.3, 2.3)
    hud.diamond(L.cx + d * spx, ly, 3 * ts, COL.magenta)
end


-- =========================================================
-- HUD: TAPES
-- =========================================================

function hud.readoutBox(x, y, w, text, side, col)
    local ts = L.ts
    local h = L.ch + 6
    local top = floor(y - h / 2)
    gfx.rect(x, top, w, h, COL.black)
    gfx.frame(x, top, w, h, COL.white)
    -- pointer notch towards the attitude
    local n = floor(h / 2)
    if side == "left" then
        gfx.fillPoly({ x + w, top, x + w + n * 0.6, y, x + w, top + h }, COL.white)
        gfx.fillPoly({ x + w - 1, top + 1, x + w - 1 + (n - 1) * 0.6, y, x + w - 1, top + h - 1 }, COL.black)
    elseif side == "right" then
        gfx.fillPoly({ x, top, x - n * 0.6, y, x, top + h }, COL.white)
        gfx.fillPoly({ x + 1, top + 1, x + 1 - (n - 1) * 0.6, y, x + 1, top + h - 1 }, COL.black)
    end
    gfx.textC(x + w / 2, top + 3, text, col or COL.white, ts)
end

function hud.drawSpeedTape(v)
    local ts = L.ts
    local x, w, y0, y1, mid = L.spdX, L.spdW, L.tapeTop, L.tapeBot, L.cy
    gfx.rect(x, y0, w, y1 - y0, COL.tapeBg)

    local pp = (y1 - y0) / DISPLAY.SPEED_RANGE

    -- overspeed band
    local yo = mid - (OVERSPEED_SPEED - v) * pp
    if yo > y0 then
        local yb = min(yo, y1)
        for yy = y0, yb - 1, 4 * ts do
            gfx.rect(x + w - 3 * ts, yy, 3 * ts, min(2 * ts, yb - yy), COL.red)
        end
    end

    local labelEvery = (pp * 5 >= L.ch + 2) and 5 or 10
    local lo = max(0, floor(v - DISPLAY.SPEED_RANGE / 2))
    local hi = ceil(v + DISPLAY.SPEED_RANGE / 2)
    for s = lo, hi do
        local y = mid - (s - v) * pp
        if y > y0 + 1 and y < y1 - 1 then
            if s % 5 == 0 then
                gfx.rect(x + w - 5 * ts, y, 5 * ts, 1, COL.white)
                if s % labelEvery == 0 and y - 4 * ts > y0 and y + 4 * ts < y1 then
                    gfx.textR(x + w - 6 * ts, y - 4 * ts, tostring(s), COL.white, ts)
                end
            elseif pp >= 3 then
                gfx.rect(x + w - 3 * ts, y, 3 * ts, 1, COL.grey)
            end
        end
    end

    gfx.frame(x, y0, w, y1 - y0, COL.tapeEdge)
    gfx.textC(x + w / 2, y0 - L.ch - 2, "SPD", COL.grey, ts)

    local col = v >= OVERSPEED_SPEED and COL.red or COL.white
    hud.readoutBox(x + 1, mid, w - 2, tostring(round(v)), "left", col)
end

function hud.drawAltTape(alt, groundY)
    local ts = L.ts
    local x, w, y0, y1, mid = L.altX, L.altW, L.tapeTop, L.tapeBot, L.cy
    gfx.rect(x, y0, w, y1 - y0, COL.tapeBg)

    local pp = (y1 - y0) / DISPLAY.ALT_RANGE

    -- ground band (hatched) below runway / airport elevation
    if groundY then
        local yg = mid - (groundY - alt) * pp
        if yg < y1 then
            local top = max(yg, y0)
            gfx.rect(x, top, 4 * ts, y1 - top, COL.ground)
            for yy = floor(top) + 2, y1 - 1, 3 * ts do
                gfx.rect(x, yy, 4 * ts, 1, COL.groundHatch)
            end
            gfx.rect(x, top, w, 1, COL.amber)
        end
    end

    local labelEvery = (pp * 10 >= L.ch + 2) and 10 or 20
    local lo = floor((alt - DISPLAY.ALT_RANGE / 2) / 5) * 5
    local hi = ceil((alt + DISPLAY.ALT_RANGE / 2) / 5) * 5
    for a = lo, hi, 5 do
        local y = mid - (a - alt) * pp
        if y > y0 + 1 and y < y1 - 1 then
            local long = a % 10 == 0
            gfx.rect(x, y, long and 5 * ts or 3 * ts, 1, long and COL.white or COL.grey)
            if a % labelEvery == 0 and y - 4 * ts > y0 and y + 4 * ts < y1 then
                gfx.text(x + 6 * ts, y - 4 * ts, tostring(a), COL.white, ts)
            end
        end
    end

    gfx.frame(x, y0, w, y1 - y0, COL.tapeEdge)
    gfx.textC(x + w / 2, y0 - L.ch - 2, "ALT", COL.grey, ts)

    hud.readoutBox(x + 1, mid, w - 2, tostring(round(alt)), "right")
end

function hud.drawVSI(vs)
    local ts = L.ts
    local x, w, y0, y1, mid = L.vsiX, L.vsiW, L.tapeTop, L.tapeBot, L.cy
    gfx.rect(x, y0, w, y1 - y0, COL.tapeBg)

    local range = DISPLAY.VSI_RANGE
    local half = min(mid - y0, y1 - mid) - 2
    local pp = half / range

    for _, v in ipairs({ -10, -5, 0, 5, 10 }) do
        if math.abs(v) <= range then
            local y = mid - v * pp
            gfx.rect(x + 1, y, v == 0 and w - 2 or 3 * ts, 1, v == 0 and COL.white or COL.grey)
        end
    end

    local vy = mid - clamp(vs, -range, range) * pp
    local col = COL.green
    if vs <= SINK_RATE_THRESHOLD then
        col = COL.amber
    end
    local bx, bw = x + 3 * ts + 2, w - 3 * ts - 4
    gfx.rect(bx, min(mid, vy), bw, max(1, math.abs(vy - mid)), col)
    gfx.rect(bx - 1, vy - ts, bw + 2, 2 * ts, COL.white)

    gfx.frame(x, y0, w, y1 - y0, COL.tapeEdge)
    gfx.textC(x + w / 2, y0 - L.ch - 2, "VS", COL.grey, ts)

    if math.abs(vs) >= 0.5 then
        local text = tostring(round(vs))
        if vs > 0 then
            gfx.textC(x + w / 2, y0 + 2, text, col, ts)
        else
            gfx.textC(x + w / 2, y1 - L.ch - 2, text, col, ts)
        end
    end
end

local COMPASS = { [0] = "N", [90] = "E", [180] = "S", [270] = "W" }

function hud.drawHeadingTape(hdg, track, appr)
    local ts = L.ts
    local x0, x1 = L.innerX0, L.innerX1
    local y0, h = L.hdgY, L.hdgH
    local cx = L.cx

    gfx.rect(x0, y0, x1 - x0, h, COL.tapeBg)
    gfx.rect(x0, y0, x1 - x0, 1, COL.tapeEdge)

    local ppd = max(2, (x1 - x0) / 70)
    local span = (x1 - x0) / 2 / ppd
    local labelEvery = (ppd * 10 >= gfx.textWidth("33", ts) + 4) and 10 or 30

    local first = floor((hdg - span) / 5) * 5
    for d = first, hdg + span, 5 do
        local x = cx + (d - hdg) * ppd
        local dn = d % 360
        if x > x0 + 1 and x < x1 - 1 then
            local long = dn % 10 == 0
            gfx.rect(x, y0 + 1, 1, long and 3 * ts or 2 * ts, long and COL.white or COL.grey)
            if dn % labelEvery == 0 then
                local label = COMPASS[dn] or tostring(round(dn / 10))
                local col = COMPASS[dn] and COL.cyan or COL.white
                local lw = gfx.textWidth(label, ts)
                if x - lw / 2 > x0 and x + lw / 2 < x1 then
                    gfx.textC(x, y0 + 3 * ts + 1, label, col, ts)
                end
            end
        end
    end

    -- runway course bug
    if appr then
        local bx = cx + angleDiff(appr.course, hdg) * ppd
        bx = clamp(bx, x0 + 3 * ts, x1 - 3 * ts)
        gfx.fillPoly({ bx - 3 * ts, y0 + 1, bx + 3 * ts, y0 + 1, bx, y0 + 4 * ts }, COL.magenta)
    end

    -- track marker
    local tx = cx + angleDiff(track, hdg) * ppd
    if tx > x0 + 2 and tx < x1 - 2 then
        gfx.fillPoly({ tx, y0 + h - 1, tx - 2 * ts, y0 + h - 1 - 3 * ts, tx + 2 * ts, y0 + h - 1 - 3 * ts }, COL.green)
    end

    -- heading readout
    local text = string.format("%03d", round(hdg) % 360)
    local bw = gfx.textWidth("888", ts) + 6
    local bh = L.ch + 4
    gfx.rect(cx - bw / 2, y0 - bh + 1, bw, bh, COL.black)
    gfx.frame(cx - bw / 2, y0 - bh + 1, bw, bh, COL.white)
    gfx.textC(cx, y0 - bh + 3, text, COL.white, ts)
end


-- =========================================================
-- HUD: TEXT, ANNUNCIATOR, INFO BAR
-- =========================================================

function hud.drawAnnunciator()
    if not warningText or os.clock() > warningUntil then
        return
    end
    local ts = L.ts
    local size = 2 * ts
    local tw = gfx.textWidth(warningText, size)
    if tw + 10 * ts > L.innerW * 0.9 then
        size = ts
        tw = gfx.textWidth(warningText, size)
    end
    local bw, bh = tw + 8 * ts, 8 * size + 5 * ts
    local x, y = L.cx - bw / 2, L.annY - bh / 2
    local c = WARN_COLORS[warningColor] or WARN_COLORS.red
    local flash = (os.clock() * 4) % 2 < 1

    if flash then
        gfx.rect(x, y, bw, bh, c.bg)
        gfx.textC(L.cx, y + (bh - 8 * size) / 2, warningText, c.fg, size)
    else
        gfx.rect(x, y, bw, bh, COL.black)
        gfx.frame(x, y, bw, bh, c.bg)
        gfx.frame(x + 1, y + 1, bw - 2, bh - 2, c.bg)
        gfx.textC(L.cx, y + (bh - 8 * size) / 2, warningText, c.bg, size)
    end
end

function hud.drawRadioAltitude(state, appr)
    local h = state.terrainAGL or state.agl
    if appr and appr.guidance and not h then
        h = appr.height
    end
    if not h or h > 60 or h < -3 then
        return
    end
    local ts = L.ts
    local text = "RA " .. round(h)
    local col = h <= RETARD_AGL and COL.amber or COL.green
    local size = ts
    local w = gfx.textWidth("RA 88", size) + 6
    local bh = 8 * size + 4
    local x = L.innerX1 - w - 10 * ts
    local y = L.hdgY - L.ch - 8 - bh
    gfx.rect(x, y, w, bh, COL.black)
    gfx.frame(x, y, w, bh, col)
    gfx.textC(x + w / 2, y + 3, text, col, size)
end

function hud.drawTopInfo(data, appr)
    local ts = L.ts
    local x = L.innerX0 + 3
    local y = 2

    if appr then
        local trkW = gfx.textWidth("TRK 888", ts) + 6
        local room = L.innerX1 - 3 - trkW - x
        local line1 = "RWY " .. appr.ident .. " " .. appr.r.name
        if type(runwayMode) ~= "number" and gfx.textWidth(line1 .. " AUTO", ts) <= room then
            line1 = line1 .. " AUTO"
        end
        if gfx.textWidth(line1, ts) > room then
            line1 = "RWY " .. appr.ident
        end
        gfx.text(x, y, line1, COL.cyan, ts, true)

        local line2
        if appr.along < 0 or (appr.along <= appr.r.len and math.abs(appr.cross) > appr.r.width) then
            line2 = "DST " .. fmtDist(appr.dist)
            if appr.gsAngle then
                line2 = line2 .. string.format("  GP %.1f", appr.gsAngle)
            end
        elseif appr.along <= appr.r.len and math.abs(appr.cross) <= appr.r.width then
            line2 = "ON RWY  " .. fmtDist(appr.r.len - appr.along) .. " LEFT"
        else
            line2 = "PAST RWY"
        end
        if y + 2 * L.ch + 4 < L.cy - L.bankR - 6 * ts then
            gfx.text(x, y + L.ch + 2, line2, COL.white, ts, true)
        end
    elseif #runways > 0 then
        local text = type(runwayMode) == "number" and ("RWY " .. runways[runwayMode].name) or "RWY AUTO"
        gfx.text(x, y, text, COL.grey, ts, true)
    end

    -- top right: track
    local trk = string.format("TRK %03d", round(data.track) % 360)
    gfx.textR(L.innerX1 - 3, y, trk, COL.green, ts, true)
end

function hud.drawInfoBar(data, thrust, state, appr)
    local ts = L.ts
    local y0 = L.vh
    local W = gfx.W
    gfx.rect(0, y0, W, L.infoH, COL.infoBg)
    gfx.rect(0, y0, W, 1, COL.darkGrey)

    local ty = y0 + 3
    local x = 3
    local sepW = 4 * ts

    local function seg(text, col)
        local w = gfx.textWidth(text, ts)
        if x + w > W - 2 then
            return false
        end
        gfx.text(x, ty, text, col, ts)
        x = x + w + sepW
        gfx.rect(x - sepW / 2 - 1, y0 + 2, 1, L.infoH - 3, COL.darkGrey)
        return true
    end

    -- throttle with bar
    local thrText = thrust.off and "THR OFF" or (thrust.takeoff and ("THR TO " .. thrust.raw) or ("THR " .. thrust.raw))
    seg(thrText, thrust.off and COL.red or (thrust.takeoff and COL.amber or COL.white))
    if not thrust.off then
        local bw = 15 * ts
        if x + bw < W then
            gfx.frame(x, ty, bw + 2, L.ch, COL.darkGrey)
            local fill = floor(bw * thrust.power / 15)
            gfx.rect(x + 1, ty + 1, fill, L.ch - 2, thrust.takeoff and COL.amber or COL.green)
            x = x + bw + 2 + sepW
        end
    end

    if not L.tapes then
        seg("SPD " .. round(data.speed), data.speed >= OVERSPEED_SPEED and COL.red or COL.white)
        seg("ALT " .. round(data.altitude), COL.white)
    end

    seg(string.format("VS %+.1f", data.verticalSpeed), COL.white)

    local agl = state.terrainAGL or state.agl
    seg(agl and ("AGL " .. round(agl)) or "AGL --", agl and COL.green or COL.grey)

    if state.airportName then
        local text = state.airportName
        if not state.insideAirport then
            text = text .. " " .. fmtDist(state.airportDistance)
        end
        seg(text, state.insideAirport and COL.cyan or COL.grey)
    end

    if state.airportGroundInhibit then
        seg("GND INH", COL.amber)
    elseif state.stallArmed then
        seg("STALL ARM", COL.amber)
    end

    -- right side: approach deviation numbers
    if appr and appr.guidance then
        local side = appr.cross >= 0 and "R" or "L"
        local text = string.format("LOC %s%d", side, round(math.abs(appr.cross)))
        if appr.gsDev then
            text = text .. string.format(" GS %+.1f", appr.gsDev)
        end
        local w = gfx.textWidth(text, ts)
        if x + w < W - 3 then
            gfx.text(W - w - 3, ty, text, COL.magenta, ts)
        end
    end
end


-- =========================================================
-- FRAME
-- =========================================================

function hud.groundElevation(state, appr)
    if state.terrainUnder then
        return state.terrainUnder
    end
    if appr and appr.dist < RUNWAY.APPROACH_RANGE then
        return appr.r.y
    end
    if state.airport then
        return state.airport.elevation
    end
    return PRESSURE_REFERENCE_ALTITUDE
end

local function renderFrame(data, thrust, state, appr)
    hud.buildCamera(data.position, data.heading, data.pitch, data.bank)

    local groundY = hud.groundElevation(state, appr)

    local visible, nearRunways = {}, {}
    for _, r in ipairs(runways) do
        local d = hud.runwayDistance(r)
        if d <= RUNWAY.DRAW_RANGE then
            visible[#visible + 1] = { r = r, d = d }
            if d <= DISPLAY.GRID_RANGE * 1.5 then
                nearRunways[#nearRunways + 1] = r
            end
        end
    end
    table.sort(visible, function(a, b) return a.d > b.d end)

    -- 3D pass
    pcall(gl.glEnd)
    gl.clear()
    glDepth = 200
    gl.glBegin()
    hud.drawSkyGround()
    local useTerrain = terrain.ok and state.terrainUnder ~= nil
    if useTerrain then
        local airborne = state.terrainAGL and state.terrainAGL > 10 and not state.insideAirport
            and not terrain.onFinal(appr)
        hud.drawTerrain3D(data, visible, TERRAIN.RELATIVE_COLOR and airborne)
    else
        for _, v in ipairs(visible) do
            hud.drawRunway3D(v.r, v.d)
        end
    end
    gl.glEnd()
    gl.render()
    gl.sync()

    -- 2D overlays
    if DISPLAY.GROUND_GRID and not useTerrain then
        hud.drawGrid(groundY, nearRunways)
    end
    for _, v in ipairs(visible) do
        hud.drawRunway2D(v.r, appr)
    end
    hud.drawHorizonLine()
    hud.drawPitchLadder(data.pitch)
    hud.drawFPM(data)
    hud.drawBankScale(data.bank)
    hud.drawAircraftSymbol()
    hud.drawDeviation(appr)

    if L.tapes then
        hud.drawSpeedTape(data.speed)
        hud.drawAltTape(data.altitude, groundY)
        hud.drawVSI(data.verticalSpeed)
    else
        hud.readoutBox(2, L.cy, gfx.textWidth("888", L.ts) + 6, tostring(round(data.speed)), nil,
            data.speed >= OVERSPEED_SPEED and COL.red or COL.white)
        local aw = gfx.textWidth("8888", L.ts) + 6
        hud.readoutBox(gfx.W - aw - 2, L.cy, aw, tostring(round(data.altitude)))
    end

    hud.drawHeadingTape(data.heading, data.track, appr)
    hud.drawRadioAltitude(state, appr)
    hud.drawTopInfo(data, appr)
    hud.drawAnnunciator()
    hud.drawInfoBar(data, thrust, state, appr)

    gpu.sync()
end

function hud.renderMessage(text, detail)
    gpu.fill(COL.infoBg)
    local ts = L.ts or 1
    gfx.textC(gfx.W / 2, gfx.H / 2 - 10 * ts, text, COL.amber, 2 * ts)
    if detail then
        gfx.textC(gfx.W / 2, gfx.H / 2 + 8 * ts, detail, COL.grey, 1)
    end
    gpu.sync()
end


-- =========================================================
-- TERMINAL (runway manager)
-- =========================================================

local status = { fps = 0, err = nil, data = nil, appr = nil }
local uiBusy = false
local uiCursor = 1

function hud.drawTerminal()
    if uiBusy then
        return
    end
    local tw, th = term.getSize()
    term.setBackgroundColor(colors.black)
    term.clear()

    term.setCursorPos(1, 1)
    term.setTextColor(colors.yellow)
    term.write("AVIONICS GPU")
    term.setTextColor(colors.lightGray)
    term.write(string.format("  %dx%d px  %d fps", gfx.W, gfx.H, status.fps))

    term.setCursorPos(1, 2)
    term.setTextColor(colors.white)
    local mode = type(runwayMode) == "number" and ("FORCED " .. runwayMode) or "AUTO"
    term.write("Runway: " .. mode)
    if status.appr then
        term.setTextColor(colors.cyan)
        term.write("  -> " .. status.appr.ident .. " " .. status.appr.r.name ..
            " " .. fmtDist(status.appr.dist))
    end

    if status.data then
        local p = status.data.position
        term.setCursorPos(1, 3)
        term.setTextColor(colors.lightGray)
        term.write(string.format("Pos %d %d %d  Hdg %03d", round(p.x), round(p.y), round(p.z),
            round(status.data.heading) % 360))
    end

    term.setCursorPos(1, 4)
    if terrain.ok then
        local st = status.state
        term.setTextColor(colors.lightGray)
        local under = st and st.terrainUnder
        term.write(string.format("Terrain: %d tiles  under %s  AGL %s  ofs %.1f",
            terrain.count, under and tostring(round(under)) or "--",
            under and tostring(round(st.terrainAGL)) or "--", terrain.offset))
    else
        term.setTextColor(colors.gray)
        term.write("Terrain: no " .. TERRAIN.FOLDER .. "/info.txt")
    end

    term.setCursorPos(1, 5)
    term.setTextColor(colors.gray)
    term.write(string.rep("-", tw))

    local listTop, listBottom = 6, th - 3
    if #runways == 0 then
        term.setCursorPos(1, listTop)
        term.setTextColor(colors.lightGray)
        term.write("No runways yet - press A to add one.")
    else
        uiCursor = clamp(uiCursor, 1, #runways)
        local rows = listBottom - listTop + 1
        local first = clamp(uiCursor - floor(rows / 2), 1, max(1, #runways - rows + 1))
        for i = first, min(#runways, first + rows - 1) do
            local r = runways[i]
            term.setCursorPos(1, listTop + i - first)
            local selected = i == uiCursor
            local forced = runwayMode == i
            term.setTextColor(forced and colors.cyan or (selected and colors.white or colors.lightGray))
            term.write(string.format("%s%2d %-8s %s L%d W%d Y%d%s",
                selected and ">" or " ", i, r.name:sub(1, 8), runwayLabel(r),
                round(r.len), round(r.width), round(r.y), r.builtin and " *" or ""))
        end
    end

    term.setCursorPos(1, th - 2)
    term.setTextColor(colors.gray)
    term.write(string.rep("-", tw))
    term.setCursorPos(1, th - 1)
    term.setTextColor(colors.lightGray)
    term.write("A add  D delete  Up/Down  Enter force")
    term.setCursorPos(1, th)
    term.write("Space AUTO  R reload  T terrain zero")

    if status.err then
        term.setCursorPos(1, th - 2)
        term.setTextColor(colors.red)
        term.write(tostring(status.err):sub(1, tw))
    end
end

function hud.ask(prompt, default)
    term.setTextColor(colors.white)
    write(prompt)
    if default ~= nil then
        term.setTextColor(colors.lightGray)
        write(" [" .. tostring(default) .. "]")
    end
    term.setTextColor(colors.white)
    write(": ")
    local s = read()
    if s == "" then
        return default
    end
    return s
end

-- Empty input = the plane's position at the moment Enter is pressed.
function hud.askLive(prompt, getter)
    while true do
        term.setTextColor(colors.white)
        write(prompt)
        term.setTextColor(colors.lightGray)
        write(" [Enter = current]")
        term.setTextColor(colors.white)
        write(": ")
        local s = read()
        if s == "" then
            local v = getter()
            if v then
                term.setTextColor(colors.lightGray)
                print("  -> " .. v)
                return v
            end
            printError("  No position data yet")
        else
            local n = tonumber(s)
            if n then
                return n
            end
            printError("  Not a number")
        end
    end
end

function hud.currentPos(axis)
    return function()
        local d = status.data
        if not d then
            return nil
        end
        return round(d.position[axis] * 10) / 10
    end
end

function hud.addRunwayDialog()
    uiBusy = true
    term.setBackgroundColor(colors.black)
    term.clear()
    term.setCursorPos(1, 1)
    term.setTextColor(colors.yellow)
    print("ADD RUNWAY")
    term.setTextColor(colors.lightGray)
    print("Enter = use the plane's current position.")
    print("Park on the START of the centreline first.")
    print("")

    local name = hud.ask("Name", "RWY" .. (#runways + 1))
    local x1 = hud.askLive("Start X", hud.currentPos("x"))
    local z1 = hud.askLive("Start Z", hud.currentPos("z"))
    local y = hud.askLive("Height Y", hud.currentPos("y"))

    term.setTextColor(colors.lightGray)
    print("")
    print("Now taxi to the END of the centreline.")
    local x2 = hud.askLive("End X", hud.currentPos("x"))
    local z2 = hud.askLive("End Z", hud.currentPos("z"))
    local width = tonumber(hud.ask("Width", RUNWAY.DEFAULT_WIDTH)) or RUNWAY.DEFAULT_WIDTH

    local r = prepRunway({ name = tostring(name), x1 = x1, z1 = z1, x2 = x2, z2 = z2, y = y, width = width })
    if r then
        runways[#runways + 1] = r
        saveRunways()
        uiCursor = #runways
        term.setTextColor(colors.green)
        print("")
        print("Saved " .. r.name .. " " .. runwayLabel(r) .. ", length " .. round(r.len))
    else
        printError("Start and end are too close - not saved.")
    end
    sleep(1.5)
    uiBusy = false
end

function hud.deleteRunwayDialog()
    local r = runways[uiCursor]
    if not r then
        return
    end
    if r.builtin then
        uiBusy = true
        term.clear()
        term.setCursorPos(1, 1)
        printError(r.name .. " is in the RUNWAYS table in the script - edit it there.")
        sleep(2)
        uiBusy = false
        return
    end
    uiBusy = true
    term.clear()
    term.setCursorPos(1, 1)
    term.setTextColor(colors.white)
    write("Delete " .. r.name .. " " .. runwayLabel(r) .. "? (y/n) ")
    local s = read()
    if s == "y" or s == "Y" then
        table.remove(runways, uiCursor)
        saveRunways()
        runwayMode = "AUTO"
        activeKey = nil
    end
    uiBusy = false
end

function hud.cycleRunwayMode()
    if #runways == 0 then
        runwayMode = "AUTO"
    elseif runwayMode == "AUTO" then
        runwayMode = 1
    elseif runwayMode < #runways then
        runwayMode = runwayMode + 1
    else
        runwayMode = "AUTO"
    end
    activeKey = nil
end

local function uiLoop()
    local timer = os.startTimer(0.5)
    hud.drawTerminal()
    while true do
        local ev, p1 = os.pullEvent()
        if ev == "timer" and p1 == timer then
            hud.drawTerminal()
            timer = os.startTimer(0.5)
        elseif ev == "tm_monitor_touch" then
            hud.cycleRunwayMode()
            hud.drawTerminal()
        elseif ev == "key" then
            if p1 == keys.up then
                uiCursor = max(1, uiCursor - 1)
            elseif p1 == keys.down then
                uiCursor = min(max(1, #runways), uiCursor + 1)
            elseif p1 == keys.enter then
                if runways[uiCursor] then
                    runwayMode = uiCursor
                    activeKey = nil
                end
            elseif p1 == keys.space then
                runwayMode = "AUTO"
                activeKey = nil
            elseif p1 == keys.a then
                os.pullEvent("char") -- swallow the typed "a"
                hud.addRunwayDialog()
                timer = os.startTimer(0.1)
            elseif p1 == keys.d or p1 == keys.delete then
                if p1 == keys.d then os.pullEvent("char") end
                hud.deleteRunwayDialog()
                timer = os.startTimer(0.1)
            elseif p1 == keys.r then
                loadRunways()
                terrain.init()
            elseif p1 == keys.t then
                -- zero the terrain: parked on flat open ground
                local d = status.data
                if terrain.ok and d then
                    local cs = terrain.cell
                    local h = terrain.cellHeight(0, floor(d.position.x / cs), floor(d.position.z / cs))
                    if h then
                        terrain.offset = round((d.position.y - h) * 10) / 10
                        terrain.saveOffset()
                    end
                end
            end
            hud.drawTerminal()
        end
    end
end


-- =========================================================
-- MAIN LOOP
-- =========================================================

function hud.setupGpu()
    gpu.refreshSize()
    sleep(0.5)
    pcall(gpu.setSize, DISPLAY.PIXELS_PER_BLOCK)
    hud.computeLayout()
end

local function displayLoop()
    hud.setupGpu()

    local frames, fpsTime = 0, os.clock()
    local lastResizeCheck = os.clock()

    while true do
        local now = os.clock()

        -- Monitor grew/shrank (blocks added or removed)
        if now - lastResizeCheck >= DISPLAY.RESIZE_CHECK then
            lastResizeCheck = now
            pcall(gpu.refreshSize)
        end
        local w, h = gpu.getSize()
        if w ~= gfx.W or h ~= gfx.H then
            pcall(gpu.setSize, DISPLAY.PIXELS_PER_BLOCK)
            hud.computeLayout()
        end

        local ok, data = pcall(getFlightData)
        if ok then
            local thrust = decodeThrust(getRawThrust())
            local appr = selectApproach(data.position, data.heading)

            terrain.tick = terrain.tick + 1
            local terrainUnder = terrain.heightAt(data.position.x, data.position.z)

            local rwyElev = nil
            if RUNWAY.FEEDS_AGL and appr and appr.dist < RUNWAY.APPROACH_RANGE then
                rwyElev = appr.r.y
            end
            if TERRAIN.FEEDS_AGL and terrainUnder then
                rwyElev = terrainUnder
            end

            local taws = terrain.predict(data, terrainUnder, appr)
            local state = updateWarnings(data, thrust, rwyElev, taws)
            state.terrainUnder = terrainUnder
            state.terrainAGL = terrainUnder and (data.altitude - terrainUnder)
            status.state = state

            status.data, status.appr = data, appr

            local okR, err = pcall(renderFrame, data, thrust, state, appr)
            if okR then
                status.err = nil
            else
                status.err = err
                pcall(computeLayout)
            end
        else
            status.err = data
            pcall(renderMessage, "NO FLIGHT DATA", tostring(data))
        end

        frames = frames + 1
        if now - fpsTime >= 1 then
            status.fps = round(frames / (now - fpsTime))
            frames, fpsTime = 0, now
        end

        sleep(DISPLAY.FRAME_INTERVAL)
    end
end

loadRunways()
terrain.init()

parallel.waitForAny(
    displayLoop,
    audioLoop,
    uiLoop
)
