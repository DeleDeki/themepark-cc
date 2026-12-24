-- =========================================================
-- SMALL PLANE COCKPIT - CC:SABLE  |  GPU EDITION V1
-- =========================================================
--
-- Same alarms and callouts as avionics.lua V5, drawn on a
-- Tom's Peripherals GPU + monitors as a synthetic-vision PFD:
--
--   * 3D sky / ground with a perspective ground grid
--   * 3D runways with threshold bars, centreline, aiming
--     points, PAPI lights and an extended centreline
--   * Speed tape | attitude + pitch ladder | altitude tape | VSI
--   * Heading tape, flight path marker, bank scale
--   * Localizer + glideslope diamonds to the active runway
--
-- SETUP
--   Computer touching (or wired to):
--     - Tom's Peripherals GPU, with Tom's monitors attached to it
--     - speaker
--     - optical sensor
--   Same .dfpwm sound files as the old script.
--
-- RUNWAYS
--   Use the computer's own terminal while the script runs:
--     A        add a runway (start/end of centreline + height)
--              Press Enter at a prompt to use the plane's
--              current position, so you can taxi to each end.
--     D        delete selected runway
--     Up/Down  select, Enter = force that runway
--     Space    back to AUTO (nearest runway you're lined up on)
--   Tapping the monitor also cycles AUTO -> runway 1 -> 2 ...
--   Runways are saved to runways.db. You can also put fixed
--   ones in the RUNWAYS table below.
-- =========================================================

local dfpwm = require("cc.audio.dfpwm")
local aeroApi = aero or aerodynamics

if not aeroApi then
    error("CC:Sable aero API not found")
end


-- =========================================================
-- AIRPORTS (unchanged)
-- =========================================================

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


-- =========================================================
-- RUNWAYS
-- =========================================================
--
-- x1/z1 = start of the centreline, x2/z2 = end of it.
-- y     = runway height. Easiest: the plane's altitude reading
--         while parked on the runway (that's what "Enter = current"
--         uses when adding one from the terminal), so AGL reads 0.
-- Both directions are usable automatically.
--
-- Example:
--   { name = "HOME", x1 = -720, z1 = -312, x2 = -590, z2 = -312, y = 71, width = 9 },
-- =========================================================

local RUNWAYS = {

}

local RUNWAY = {

    FILE = "runways.db",

    DEFAULT_WIDTH = 9,

    -- Glidepath angle for the GS diamond and PAPI.
    GLIDE_SLOPE = 3.0,

    -- Aiming point = this fraction down the runway (max AIM_MAX blocks).
    AIM_FRACTION = 0.15,
    AIM_MAX = 40,

    -- Runway becomes "active" for guidance inside this distance.
    APPROACH_RANGE = 3000,

    -- Draw runways closer than this. Markings closer than MARKING_RANGE.
    DRAW_RANGE = 4000,
    MARKING_RANGE = 1000,

    -- LOC/GS diamonds only show when heading is within this of
    -- the runway course.
    GUIDANCE_ALIGN = 45,

    -- Full deflection of the deviation scales (2 dots), degrees.
    LOC_FULL_SCALE = 5,
    GS_FULL_SCALE = 1.4,

    -- Length of the dashed extended centreline, blocks.
    EXTENDED_CENTERLINE = 900,

    PAPI = true,

    -- true = when inside an airport radius and a runway is active,
    -- AGL (and so callouts / RETARD / SINK RATE) uses the runway
    -- height instead of the airport elevation.
    FEEDS_AGL = false,
}


-- =========================================================
-- ORIENTATION (unchanged)
-- =========================================================
--
-- CONFIRMED FROM YOUR TEST:
--
-- Roll left changed old PITCH
-- -> Euler axis 3 = BANK
--
-- Pitch up changed old BANK negatively
-- -> Euler axis 1 = PITCH
-- -> invert sign
-- =========================================================

local BANK_EULER_AXIS = 3
local PITCH_EULER_AXIS = 1

local BANK_SIGN = 1
local PITCH_SIGN = -1

local BANK_ZERO_DEG = 0
local PITCH_ZERO_DEG = 0


-- =========================================================
-- HEADING (new - needed for the 3D view)
-- =========================================================
--
-- Your pitch calibration means the nose points along the
-- sub-level's +Z axis, so FORWARD = {0, 0, 1}.
--
-- Check: fly towards north (-Z). Heading should read 360/N.
--   Reads 180    -> set OFFSET = 180
--   East/west swapped (flying +X reads 270) -> INVERT = true
--
-- SOURCE = "track" uses the direction you're moving instead
-- of where the nose points (only while moving).
-- =========================================================

local HEADING = {
    FORWARD = { 0, 0, 1 },
    OFFSET = 0,
    INVERT = false,
    SOURCE = "orientation",
}


-- =========================================================
-- AIRPORT GROUND INHIBIT (unchanged)
-- =========================================================

local AIRPORT_GROUND_INHIBIT_HEIGHT = 10


-- =========================================================
-- BANK WARNING (unchanged)
-- =========================================================

local BANK_WARNING_ANGLE = 40
local BANK_WARNING_REPEAT = 3


-- =========================================================
-- STALL (unchanged)
-- =========================================================

local STALL_MIN_SPEED = 2
local STALL_CLIMB_ARM_ANGLE = 30
local STALL_ARM_HOLD = 3.0
local STALL_EFFECTIVE_SPEED = 32
local STALL_VERTICAL_ACCEL = -0.8
local STALL_LOW_VS = 4
local STALL_WARNING_REPEAT = 1.2
local PRESSURE_REFERENCE_ALTITUDE = 63


-- =========================================================
-- OVERSPEED / SINK RATE / PULL UP / TERRAIN / RETARD (unchanged)
-- =========================================================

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
-- 0 = minimum running power, 1-13 = increasing power, 14 / 15 = OFF
local RETARD_THRUST_THRESHOLD = 0
local RETARD_REPEAT = 1.2


-- =========================================================
-- SOUNDS (unchanged)
-- =========================================================

local SOUND_BANK = "bank_angle.dfpwm"
local SOUND_STALL = "stall.dfpwm"
local SOUND_OVERSPEED = "overspeed.dfpwm"
local SOUND_SINK_RATE = "sink_rate.dfpwm"
local SOUND_PULL_UP = "pull_up.dfpwm"
local SOUND_TERRAIN = "terrain.dfpwm"
local SOUND_APPROACHING_MINIMUMS = "approaching_minimums.dfpwm"
local SOUND_MINIMUMS = "minimums.dfpwm"
local SOUND_RETARD = "retard.dfpwm"

local ALTITUDE_CALLOUTS = {
    { altitude = 30, sound = "30.dfpwm" },
    { altitude = 20, sound = "20.dfpwm", after = SOUND_APPROACHING_MINIMUMS },
    { altitude = 10, sound = "10.dfpwm", after = SOUND_MINIMUMS },
}


-- =========================================================
-- DISPLAY
-- =========================================================

local DISPLAY = {

    -- GPU pixels per monitor block, 16..64. 64 = sharpest.
    -- Lower it if the server/network struggles.
    PIXELS_PER_BLOCK = 64,

    -- Seconds between frames (alarms are checked every frame).
    FRAME_INTERVAL = 0.05,

    -- Vertical field of view of the attitude/3D view, degrees.
    -- Smaller = runways look bigger, but less pitch fits on screen.
    FOV = 32,

    -- Camera height above the sub-level position, blocks. Without
    -- it the runway is edge-on (invisible) while you're parked on it.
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


-- =========================================================
-- PERIPHERALS
-- =========================================================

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


-- =========================================================
-- AUDIO QUEUE (unchanged)
-- =========================================================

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


-- =========================================================
-- THROTTLE (unchanged)
-- =========================================================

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
        power = raw >= 14 and 0 or raw,
        off = raw >= 14
    }
end


-- =========================================================
-- AIRPORT SYSTEM (unchanged)
-- =========================================================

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


-- =========================================================
-- WARNING DISPLAY
-- =========================================================

local warningText = nil
local warningUntil = 0
local warningColor = "red"

local function showWarning(text, duration, color)
    warningText = text
    warningUntil = os.clock() + duration
    warningColor = color or "red"
end


-- =========================================================
-- PRESSURE (unchanged)
-- =========================================================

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


-- =========================================================
-- FLIGHT DATA
-- =========================================================

-- Unit quaternion components from CC: Advanced Math quaternion
-- (fields v = vector, a = scalar) or a plain {x,y,z,w} table.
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


-- =========================================================
-- WARNING STATE (unchanged)
-- =========================================================

local lastBank = -100
local lastStall = -100
local lastOverspeed = -100
local lastSinkRate = -100
local lastPullUp = -100
local lastTerrain = -100
local lastRetard = -100

local previousAGL = nil
local previousAirport = nil

local previousAltitude = nil
local previousAltitudeTime = nil
local altitudeTrendVS = 0

local previousVerticalSpeed = nil
local verticalAcceleration = 0

local lastSteepClimb = -100


-- =========================================================
-- WARNING LOGIC (unchanged, except optional runway AGL)
-- =========================================================

local function updateWarnings(data, thrust, runwayElevation)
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
        elseif terrainDetected then
            showWarning("TERRAIN", 0.5, "red")
            if now - lastTerrain >= TERRAIN_REPEAT then
                queueSound(SOUND_TERRAIN, 95)
                lastTerrain = now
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
        stallArmed = stallArmed
    }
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

local function computeLayout()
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

local function buildCamera(pos, hdg, pitch, bank)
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

local function toCam(x, y, z)
    local dx, dy, dz = x - cam.px, y - cam.py, z - cam.pz
    return dx * cam.rx + dy * cam.ry + dz * cam.rz,
           dx * cam.ux + dy * cam.uy + dz * cam.uz,
           dx * cam.fx + dy * cam.fy + dz * cam.fz
end

local function project(x, y, z)
    return cam.cx + cam.f * x / z, cam.cy - cam.f * y / z
end

-- World direction -> screen (points at infinity), nil if behind.
local function projectDir(dx, dy, dz)
    local z = dx * cam.fx + dy * cam.fy + dz * cam.fz
    if z <= 1e-3 then
        return nil
    end
    local x = dx * cam.rx + dy * cam.ry + dz * cam.rz
    local y = dx * cam.ux + dy * cam.uy + dz * cam.uz
    return project(x, y, z)
end

local function worldToScreen(x, y, z)
    local cx, cy, cz = toCam(x, y, z)
    if cz < NEAR then
        return nil
    end
    local sx, sy = project(cx, cy, cz)
    return sx, sy, cz
end

-- Keep the part of polygon pts {x,y,...} where a*x + b*y + c >= 0.
local function clipHalf(pts, a, b, c)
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

local function clipToView(pts)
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
    pts = clipHalf(pts, 1, 0, 0)
    pts = clipHalf(pts, -1, 0, W)
    pts = clipHalf(pts, 0, 1, 0)
    pts = clipHalf(pts, 0, -1, H)
    return pts
end

local function emitTri(x1, y1, x2, y2, x3, y3, z, kx, ky)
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
local function emitPoly(pts, col)
    local n = #pts / 2
    if n < 3 then
        return
    end
    glDepth = glDepth - 0.01
    local z = glDepth
    local kx, ky = 2 / glW, 2 / glH
    gl.glColor(col[1], col[2], col[3])
    for i = 2, n - 1 do
        emitTri(pts[1], pts[2], pts[2 * i - 1], pts[2 * i], pts[2 * i + 1], pts[2 * i + 2], z, kx, ky)
    end
end

-- World polygon {x,y,z, x,y,z, ...} -> near clip -> project -> view clip -> GPU.
local function poly3D(world, col)
    local c = {}
    for i = 1, #world, 3 do
        local x, y, z = toCam(world[i], world[i + 1], world[i + 2])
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
        local sx, sy = project(clipped[i], clipped[i + 1], clipped[i + 2])
        scr[#scr + 1] = sx
        scr[#scr + 1] = sy
    end
    emitPoly(clipToView(scr), col)
end

-- World line -> near clip -> 2D line (drawn on the GPU directly).
local function line3D(ax, ay, az, bx, by, bz, col, clip, shadow)
    local x1, y1, z1 = toCam(ax, ay, az)
    local x2, y2, z2 = toCam(bx, by, bz)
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
    local sx1, sy1 = project(x1, y1, z1)
    local sx2, sy2 = project(x2, y2, z2)
    if shadow then
        gfx.sline(sx1, sy1, sx2, sy2, col, clip)
    else
        gfx.line(sx1, sy1, sx2, sy2, col, clip)
    end
end

-- Horizon function g(px,py) = A*px + B*py + C  (> 0 above horizon)
local function horizonCoeffs()
    local f = cam.f
    local A = cam.ry / f
    local B = -cam.uy / f
    local C = cam.fy - cam.ry * cam.cx / f + cam.uy * cam.cy / f
    return A, B, C
end


-- =========================================================
-- SCENE: SKY, GROUND, GRID, RUNWAYS
-- =========================================================

local function bandColor(stops, i)
    local a, b = stops[i], stops[i + 1] or stops[i]
    return { (a[2] + b[2]) / 2, (a[3] + b[3]) / 2, (a[4] + b[4]) / 2 }
end

local function drawSkyGround()
    local A, B, C = horizonCoeffs()
    local W, H = glW, glH
    local rectPts = { 0, 0, W, 0, W, H, 0, H }

    -- Sky bands: between k[i] and k[i+1]
    for i = 1, #SKY_STOPS do
        local kLo = SKY_STOPS[i][1]
        local kHi = SKY_STOPS[i + 1] and SKY_STOPS[i + 1][1]
        local p = clipHalf(rectPts, A, B, C - kLo)
        if kHi then
            p = clipHalf(p, -A, -B, kHi - C)
        end
        emitPoly(p, bandColor(SKY_STOPS, i))
    end

    -- Ground bands: between k[i] (closer to horizon) and k[i+1]
    for i = 1, #GROUND_STOPS do
        local kHi = GROUND_STOPS[i][1]
        local kLo = GROUND_STOPS[i + 1] and GROUND_STOPS[i + 1][1]
        local p = clipHalf(rectPts, -A, -B, kHi - C)
        if kLo then
            p = clipHalf(p, A, B, C - kLo)
        end
        emitPoly(p, bandColor(GROUND_STOPS, i))
    end
end

local function drawHorizonLine()
    local A, B, C = horizonCoeffs()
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
local function rwPoint(r, a, l)
    return r.x1 + r.ux * a + r.nx * l, r.z1 + r.uz * a + r.nz * l
end

local function rwQuad(r, a0, a1, l0, l1, col, y)
    local x1, z1 = rwPoint(r, a0, l0)
    local x2, z2 = rwPoint(r, a1, l0)
    local x3, z3 = rwPoint(r, a1, l1)
    local x4, z4 = rwPoint(r, a0, l1)
    poly3D({ x1, y, z1, x2, y, z2, x3, y, z3, x4, y, z4 }, col)
end

local function runwayDistance(r)
    -- distance from camera to the runway rectangle (horizontal)
    local rx, rz = cam.px - r.x1, cam.pz - r.z1
    local a = clamp(rx * r.ux + rz * r.uz, 0, r.len)
    local l = clamp(rx * r.nx + rz * r.nz, -r.width / 2, r.width / 2)
    local x, z = rwPoint(r, a, l)
    return sqrt((cam.px - x) ^ 2 + (cam.pz - z) ^ 2)
end

local function drawRunway3D(r, dist)
    local y = r.y
    local hw = r.width / 2
    local len = r.len

    rwQuad(r, 0, len, -hw, hw, ASPHALT, y)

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
        rwQuad(r, thStart, thStart + thLen, lc - barW / 2, lc + barW / 2, MARKING, my)
        rwQuad(r, len - thStart - thLen, len - thStart, lc - barW / 2, lc + barW / 2, MARKING, my)
    end

    -- Aiming points at both ends
    local aim = min(len * RUNWAY.AIM_FRACTION, RUNWAY.AIM_MAX)
    local aimLen = clamp(len * 0.06, 3, 14)
    local aimW = max(0.6, r.width * 0.1)
    local aimL = r.width * 0.28
    for _, a in ipairs({ aim, len - aim - aimLen }) do
        rwQuad(r, a, a + aimLen, -aimL - aimW / 2, -aimL + aimW / 2, MARKING, my)
        rwQuad(r, a, a + aimLen, aimL - aimW / 2, aimL + aimW / 2, MARKING, my)
    end

    -- Centreline dashes
    local dash = clamp(len * 0.04, 3, 10)
    local gap = dash * 0.75
    local cw = max(0.35, r.width * 0.05)
    local a = thStart + thLen + 4
    local stop = len - thStart - thLen - 4
    while a + dash <= stop do
        rwQuad(r, a, a + dash, -cw, cw, MARKING, my)
        a = a + dash + gap
    end
end

local function drawRunway2D(r, appr)
    local y = r.y
    local hw = r.width / 2
    local clip = L.viewClip

    -- Edge lines (keeps far runways visible)
    local ax, az = rwPoint(r, 0, -hw)
    local bx, bz = rwPoint(r, r.len, -hw)
    local cx, cz = rwPoint(r, r.len, hw)
    local dx, dz = rwPoint(r, 0, hw)
    line3D(ax, y, az, bx, y, bz, COL.rwyEdge, clip)
    line3D(dx, y, dz, cx, y, cz, COL.rwyEdge, clip)
    line3D(ax, y, az, dx, y, dz, COL.rwyEdge, clip)
    line3D(bx, y, bz, cx, y, cz, COL.rwyEdge, clip)

    if not appr or appr.r ~= r then
        return
    end

    -- Extended centreline (dashed, magenta) out from the threshold
    local ext = RUNWAY.EXTENDED_CENTERLINE
    local s = 8
    while s < ext do
        local e = min(s + 24, ext)
        line3D(appr.tx - appr.ux * s, y, appr.tz - appr.uz * s,
               appr.tx - appr.ux * e, y, appr.tz - appr.uz * e,
               COL.magenta, clip)
        s = s + 48
    end

    -- Runway number at the active threshold
    local thLen = clamp(r.len * 0.06, 3, 15)
    local nx, nz = appr.tx + appr.ux * (thLen + 5), appr.tz + appr.uz * (thLen + 5)
    local lx, ly = worldToScreen(nx - appr.nx * hw, y, nz - appr.nz * hw)
    local rx, ry = worldToScreen(nx + appr.nx * hw, y, nz + appr.nz * hw)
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
            local sx, sy, sz = worldToScreen(px, y + 0.5, pz)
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
local function subtractRunway(segs, r)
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

local function drawGrid(groundY, nearRunways)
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
            segs = subtractRunway(segs, r)
        end
        for _, s in ipairs(segs) do
            line3D(s[1], groundY, s[2], s[3], groundY, s[4], COL.grid, clip)
        end
    end

    for i = -n, n do
        local x = gx0 + i * sp
        drawSeg(x, gz0 - range, x, gz0 + range)
        local z = gz0 + i * sp
        drawSeg(gx0 - range, z, gx0 + range, z)
    end
end


-- =========================================================
-- HUD: ATTITUDE SYMBOLOGY
-- =========================================================

local function drawPitchLadder(pitch)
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

            local lox, loy = projectDir(dx - cam.hrx * half, dy, dz - cam.hrz * half)
            local lix, liy = projectDir(dx - cam.hrx * g, dy, dz - cam.hrz * g)
            local rix, riy = projectDir(dx + cam.hrx * g, dy, dz + cam.hrz * g)
            local rox, roy = projectDir(dx + cam.hrx * half, dy, dz + cam.hrz * half)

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

local function drawAircraftSymbol()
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

local function drawFPM(data)
    if data.speed < 1.5 then
        return
    end
    local v = data.velocity
    local sx, sy = projectDir(v.x, v.y, v.z)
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

local function drawBankScale(bank)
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

local function diamond(x, y, s, col)
    gfx.fillPoly({ x, y - s - 1, x + s + 1, y, x, y + s + 1, x - s - 1, y }, COL.black)
    gfx.fillPoly({ x, y - s, x + s, y, x, y + s, x - s, y }, col)
end

local function drawDeviation(appr)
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
        diamond(gx, L.cy + d * sp, 3 * ts, COL.magenta)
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
    diamond(L.cx + d * spx, ly, 3 * ts, COL.magenta)
end


-- =========================================================
-- HUD: TAPES
-- =========================================================

local function readoutBox(x, y, w, text, side, col)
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

local function drawSpeedTape(v)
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
    readoutBox(x + 1, mid, w - 2, tostring(round(v)), "left", col)
end

local function drawAltTape(alt, groundY)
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

    readoutBox(x + 1, mid, w - 2, tostring(round(alt)), "right")
end

local function drawVSI(vs)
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

local function drawHeadingTape(hdg, track, appr)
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

local function drawAnnunciator()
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

local function drawRadioAltitude(state, appr)
    local h = state.agl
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

local function drawTopInfo(data, appr)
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
        if appr.along < 0 then
            line2 = "DST " .. fmtDist(appr.dist)
            if appr.gsAngle then
                line2 = line2 .. string.format("  GP %.1f", appr.gsAngle)
            end
        elseif appr.along <= appr.r.len then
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

local function drawInfoBar(data, thrust, state, appr)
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
    local thrText = thrust.off and "THR OFF" or ("THR " .. thrust.raw)
    seg(thrText, thrust.off and COL.red or COL.white)
    if not thrust.off then
        local bw = 15 * ts
        if x + bw < W then
            gfx.frame(x, ty, bw + 2, L.ch, COL.darkGrey)
            local fill = floor(bw * thrust.power / 13)
            gfx.rect(x + 1, ty + 1, fill, L.ch - 2, thrust.power >= 11 and COL.amber or COL.green)
            x = x + bw + 2 + sepW
        end
    end

    if not L.tapes then
        seg("SPD " .. round(data.speed), data.speed >= OVERSPEED_SPEED and COL.red or COL.white)
        seg("ALT " .. round(data.altitude), COL.white)
    end

    seg(string.format("VS %+.1f", data.verticalSpeed), COL.white)

    local agl = state.agl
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

local function groundElevation(state, appr)
    if appr and appr.dist < RUNWAY.APPROACH_RANGE then
        return appr.r.y
    end
    if state.airport then
        return state.airport.elevation
    end
    return PRESSURE_REFERENCE_ALTITUDE
end

local function renderFrame(data, thrust, state, appr)
    buildCamera(data.position, data.heading, data.pitch, data.bank)

    local groundY = groundElevation(state, appr)

    local visible, nearRunways = {}, {}
    for _, r in ipairs(runways) do
        local d = runwayDistance(r)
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
    drawSkyGround()
    for _, v in ipairs(visible) do
        drawRunway3D(v.r, v.d)
    end
    gl.glEnd()
    gl.render()
    gl.sync()

    -- 2D overlays
    if DISPLAY.GROUND_GRID then
        drawGrid(groundY, nearRunways)
    end
    for _, v in ipairs(visible) do
        drawRunway2D(v.r, appr)
    end
    drawHorizonLine()
    drawPitchLadder(data.pitch)
    drawFPM(data)
    drawBankScale(data.bank)
    drawAircraftSymbol()
    drawDeviation(appr)

    if L.tapes then
        drawSpeedTape(data.speed)
        drawAltTape(data.altitude, groundY)
        drawVSI(data.verticalSpeed)
    else
        readoutBox(2, L.cy, gfx.textWidth("888", L.ts) + 6, tostring(round(data.speed)), nil,
            data.speed >= OVERSPEED_SPEED and COL.red or COL.white)
        local aw = gfx.textWidth("8888", L.ts) + 6
        readoutBox(gfx.W - aw - 2, L.cy, aw, tostring(round(data.altitude)))
    end

    drawHeadingTape(data.heading, data.track, appr)
    drawRadioAltitude(state, appr)
    drawTopInfo(data, appr)
    drawAnnunciator()
    drawInfoBar(data, thrust, state, appr)

    gpu.sync()
end

local function renderMessage(text, detail)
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

local function drawTerminal()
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
    term.setTextColor(colors.gray)
    term.write(string.rep("-", tw))

    local listTop, listBottom = 5, th - 3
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
    term.write("Space AUTO  R reload  (* = in script)")

    if status.err then
        term.setCursorPos(1, th - 2)
        term.setTextColor(colors.red)
        term.write(tostring(status.err):sub(1, tw))
    end
end

local function ask(prompt, default)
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
local function askLive(prompt, getter)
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

local function currentPos(axis)
    return function()
        local d = status.data
        if not d then
            return nil
        end
        return round(d.position[axis] * 10) / 10
    end
end

local function addRunwayDialog()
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

    local name = ask("Name", "RWY" .. (#runways + 1))
    local x1 = askLive("Start X", currentPos("x"))
    local z1 = askLive("Start Z", currentPos("z"))
    local y = askLive("Height Y", currentPos("y"))

    term.setTextColor(colors.lightGray)
    print("")
    print("Now taxi to the END of the centreline.")
    local x2 = askLive("End X", currentPos("x"))
    local z2 = askLive("End Z", currentPos("z"))
    local width = tonumber(ask("Width", RUNWAY.DEFAULT_WIDTH)) or RUNWAY.DEFAULT_WIDTH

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

local function deleteRunwayDialog()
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

local function cycleRunwayMode()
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
    drawTerminal()
    while true do
        local ev, p1 = os.pullEvent()
        if ev == "timer" and p1 == timer then
            drawTerminal()
            timer = os.startTimer(0.5)
        elseif ev == "tm_monitor_touch" then
            cycleRunwayMode()
            drawTerminal()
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
                addRunwayDialog()
                timer = os.startTimer(0.1)
            elseif p1 == keys.d or p1 == keys.delete then
                if p1 == keys.d then os.pullEvent("char") end
                deleteRunwayDialog()
                timer = os.startTimer(0.1)
            elseif p1 == keys.r then
                loadRunways()
            end
            drawTerminal()
        end
    end
end


-- =========================================================
-- MAIN LOOP
-- =========================================================

local function setupGpu()
    gpu.refreshSize()
    sleep(0.5)
    pcall(gpu.setSize, DISPLAY.PIXELS_PER_BLOCK)
    computeLayout()
end

local function displayLoop()
    setupGpu()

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
            computeLayout()
        end

        local ok, data = pcall(getFlightData)
        if ok then
            local thrust = decodeThrust(getRawThrust())
            local appr = selectApproach(data.position, data.heading)

            local rwyElev = nil
            if RUNWAY.FEEDS_AGL and appr and appr.dist < RUNWAY.APPROACH_RANGE then
                rwyElev = appr.r.y
            end

            local state = updateWarnings(data, thrust, rwyElev)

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

parallel.waitForAny(
    displayLoop,
    audioLoop,
    uiLoop
)
