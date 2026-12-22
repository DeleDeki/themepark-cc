-- =========================================================
-- SMALL PLANE COCKPIT - CC:SABLE V5
-- =========================================================

local dfpwm = require("cc.audio.dfpwm")
local aeroApi = aero or aerodynamics

if not aeroApi then
    error("CC:Sable aero API not found")
end


-- =========================================================
-- AIRPORTS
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
-- ORIENTATION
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

-- nil = automatic (fits about +/-30 deg on screen, = 10 on a 1-block monitor).
-- Set a number to force degrees per row.
local PITCH_DEGREES_PER_ROW = nil


-- =========================================================
-- AIRPORT GROUND INHIBIT
-- =========================================================
--
-- When inside airport radius AND within +/-10 blocks
-- of runway elevation:
--
-- STALL       OFF
-- OVERSPEED   OFF
-- BANK ANGLE  OFF
-- SINK RATE   OFF
-- TERRAIN     OFF
-- PULL UP     OFF
--
-- Landing altitude callouts and RETARD still work.
-- =========================================================

local AIRPORT_GROUND_INHIBIT_HEIGHT = 10


-- =========================================================
-- BANK WARNING
-- =========================================================

local BANK_WARNING_ANGLE = 40
local BANK_WARNING_REPEAT = 3


-- =========================================================
-- STALL
-- =========================================================
--
-- A steep climb ARMS the stall detector.
--
-- Then if climb performance collapses while
-- pressure-adjusted speed is low:
--
-- STALL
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
-- OVERSPEED
-- =========================================================

local OVERSPEED_SPEED = 40
local OVERSPEED_REPEAT = 1.0


-- =========================================================
-- SINK RATE
-- =========================================================

local SINK_RATE_THRESHOLD = -8
local SINK_RATE_MAX_AGL = 40
local SINK_RATE_REPEAT = 2.5


-- =========================================================
-- PULL UP
-- =========================================================
--
-- Outside airports:
--
-- optical hit       -> TERRAIN
-- distance <= 7     -> PULL UP
-- =========================================================

local PULL_UP_TERRAIN_DISTANCE = 7
local PULL_UP_REPEAT = 1.5


-- =========================================================
-- TERRAIN
-- =========================================================

local TERRAIN_REPEAT = 1.2

-- Prevent crashed/stationary plane screaming forever.
local TERRAIN_MIN_SPEED = 0.5
local TERRAIN_MIN_VERTICAL_SPEED = 0.2


-- =========================================================
-- RETARD
-- =========================================================

local RETARD_AGL = 5

-- 0 = minimum running power
-- 1-13 = increasing power
-- 14 / 15 = OFF
local RETARD_THRUST_THRESHOLD = 0

local RETARD_REPEAT = 1.2


-- =========================================================
-- SOUNDS
-- =========================================================

local SOUND_BANK =
    "bank_angle.dfpwm"

local SOUND_STALL =
    "stall.dfpwm"

local SOUND_OVERSPEED =
    "overspeed.dfpwm"

local SOUND_SINK_RATE =
    "sink_rate.dfpwm"

local SOUND_PULL_UP =
    "pull_up.dfpwm"

local SOUND_TERRAIN =
    "terrain.dfpwm"

local SOUND_APPROACHING_MINIMUMS =
    "approaching_minimums.dfpwm"

local SOUND_MINIMUMS =
    "minimums.dfpwm"

local SOUND_RETARD =
    "retard.dfpwm"


local ALTITUDE_CALLOUTS = {

    {
        altitude = 30,
        sound = "30.dfpwm"
    },

    {
        altitude = 20,
        sound = "20.dfpwm",
        after = SOUND_APPROACHING_MINIMUMS
    },

    {
        altitude = 10,
        sound = "10.dfpwm",
        after = SOUND_MINIMUMS
    }

}


-- =========================================================
-- PERIPHERALS
-- =========================================================

local monitor =
    peripheral.find("monitor")

local speaker =
    peripheral.find("speaker")

local optical =
    peripheral.find("optical_sensor")


-- Fallback optical detection
if not optical then

    for _, name in ipairs(
        peripheral.getNames()
    ) do

        local p =
            peripheral.wrap(name)

        if
            p
            and
            type(p.hasHit) == "function"
            and
            type(p.getDistance) == "function"
        then

            optical = p
            break

        end

    end

end


if not monitor then
    error("No monitor found")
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
-- MONITOR
-- =========================================================

-- 0.5 is the smallest text scale (most characters / most detail).
local MONITOR_TEXT_SCALE = 0.5

-- Monitors at least this many characters wide get the wide layout:
--
--   SPEED TAPE | ARTIFICIAL HORIZON | ALTITUDE TAPE
--
-- Narrower monitors keep the original compact layout.
-- At text scale 0.5: 1 block = 15 wide, 2 blocks = 39, 3 blocks = 64.
local WIDE_LAYOUT_MIN_WIDTH = 30

-- How many units one row of each tape represents.
local SPEED_TAPE_STEP = 2
local ALTITUDE_TAPE_STEP = 5

monitor.setTextScale(MONITOR_TEXT_SCALE)
monitor.setCursorBlink(false)

local width, height =
    monitor.getSize()


-- =========================================================
-- HELPERS
-- =========================================================

local function round(n)

    if n >= 0 then
        return math.floor(n + 0.5)
    else
        return math.ceil(n - 0.5)
    end

end


local function clamp(
    n,
    low,
    high
)

    return math.max(
        low,
        math.min(
            high,
            n
        )
    )

end


local function normalizeDegrees(angle)

    angle =
        angle % 360

    if angle > 180 then
        angle =
            angle - 360
    end

    return angle

end


local function atan2(
    y,
    x
)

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


local function clearRow(
    y,
    bg
)

    monitor.setBackgroundColor(bg)

    monitor.setCursorPos(
        1,
        y
    )

    monitor.write(
        string.rep(
            " ",
            width
        )
    )

end


local function writeAt(
    x,
    y,
    text,
    fg,
    bg
)

    monitor.setCursorPos(
        x,
        y
    )

    monitor.setTextColor(
        fg or colors.white
    )

    monitor.setBackgroundColor(
        bg or colors.black
    )

    monitor.write(text)

end


local function writeCenter(
    y,
    text,
    fg,
    bg
)

    local x =
        math.floor(
            (width - #text) / 2
        ) + 1


    if x < 1 then
        x = 1
    end


    writeAt(
        x,
        y,
        string.sub(
            text,
            1,
            width
        ),
        fg,
        bg
    )

end


local function drawPairRow(
    y,
    leftText,
    rightText,
    compactLeft,
    compactRight
)

    clearRow(
        y,
        colors.black
    )


    if
        #leftText
        +
        #rightText
        +
        1
        >
        width
    then

        leftText =
            compactLeft or leftText

        rightText =
            compactRight or rightText

    end


    writeAt(
        1,
        y,
        leftText,
        colors.white,
        colors.black
    )


    local rightX =
        width
        -
        #rightText
        +
        1


    if rightX <= #leftText then
        rightX =
            #leftText + 1
    end


    if rightX <= width then

        writeAt(
            rightX,
            y,
            rightText,
            colors.white,
            colors.black
        )

    end

end


-- =========================================================
-- AUDIO QUEUE
-- =========================================================

local soundQueue = {}
local currentlyPlaying = nil
local queueOrder = 0


local function soundAlreadyQueued(path)

    if currentlyPlaying == path then
        return true
    end


    for _, sound in ipairs(
        soundQueue
    ) do

        if sound.path == path then
            return true
        end

    end


    return false

end


local function queueSound(
    path,
    priority
)

    if not fs.exists(path) then
        return
    end


    if soundAlreadyQueued(path) then
        return
    end


    queueOrder =
        queueOrder + 1


    table.insert(
        soundQueue,
        {
            path = path,
            priority = priority or 1,
            order = queueOrder
        }
    )


    table.sort(
        soundQueue,

        function(a, b)

            if a.priority == b.priority then
                return a.order < b.order
            end

            return a.priority > b.priority

        end
    )

end


local function playSound(path)

    currentlyPlaying =
        path


    local file =
        fs.open(
            path,
            "rb"
        )


    if not file then

        currentlyPlaying =
            nil

        return

    end


    local decoder =
        dfpwm.make_decoder()


    while true do

        local chunk =
            file.read(
                16 * 1024
            )


        if not chunk then
            break
        end


        local buffer =
            decoder(chunk)


        while not speaker.playAudio(
            buffer
        ) do

            os.pullEvent(
                "speaker_audio_empty"
            )

        end

    end


    file.close()

    currentlyPlaying =
        nil

end


local function audioLoop()

    while true do

        if #soundQueue > 0 then

            local sound =
                table.remove(
                    soundQueue,
                    1
                )


            playSound(
                sound.path
            )

        else

            sleep(0.05)

        end

    end

end


-- =========================================================
-- THROTTLE
-- =========================================================

local sides = {

    "top",
    "bottom",
    "left",
    "right",
    "front",
    "back"

}


local function getRawThrust()

    local strongest =
        0


    for _, side in ipairs(
        sides
    ) do

        if not peripheral.isPresent(
            side
        ) then

            local value =
                redstone.getAnalogInput(
                    side
                )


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

        power =
            raw >= 14
            and 0
            or raw,

        off =
            raw >= 14

    }

end


-- =========================================================
-- AIRPORT SYSTEM
-- =========================================================

local function getClosestAirport(
    position
)

    local closestName =
        nil

    local closest =
        nil

    local closestDistance =
        math.huge


    for name, airport in pairs(
        AIRPORTS
    ) do

        local dx =
            position.x
            -
            airport.x


        local dz =
            position.z
            -
            airport.z


        local distance =
            math.sqrt(
                dx * dx
                +
                dz * dz
            )


        if distance < closestDistance then

            closestName =
                name

            closest =
                airport

            closestDistance =
                distance

        end

    end


    return
        closestName,
        closest,
        closestDistance

end


-- =========================================================
-- WARNING DISPLAY
-- =========================================================

local warningText = nil
local warningUntil = 0
local warningColor = colors.red


local function showWarning(
    text,
    duration,
    color
)

    warningText =
        text

    warningUntil =
        os.clock()
        +
        duration

    warningColor =
        color or colors.red

end


-- =========================================================
-- LAYOUT
-- =========================================================
--
-- Recomputed whenever the monitor size changes, so you can
-- add/remove monitor blocks without restarting.
-- =========================================================

local layout = nil


local function computeLayout()

    width, height =
        monitor.getSize()

    local L = {
        width = width,
        height = height
    }

    L.wide =
        width >= WIDE_LAYOUT_MIN_WIDTH
        and
        height >= 6

    if L.wide then

        L.tapeWidth =
            clamp(
                math.floor(width * 0.15),
                7,
                12
            )

        -- Horizon sits between the two tapes
        L.hx1 = L.tapeWidth + 1
        L.hx2 = width - L.tapeWidth
        L.hy1 = 2
        L.hy2 = height - 1

        L.bankRow = 1
        L.warningRow = L.hy1 + 1

    else

        -- Original 1-block layout
        L.hx1 = 1
        L.hx2 = width
        L.hy1 = 3
        L.hy2 = height - 2

        L.bankRow = 2
        L.warningRow = 2

    end


    local horizonRows =
        L.hy2 - L.hy1 + 1

    -- Auto: about +/-30 degrees of pitch fits on screen.
    -- On a 1-block monitor this works out to 10, as before.
    L.pitchPerRow =
        PITCH_DEGREES_PER_ROW
        or
        clamp(
            60 / math.max(horizonRows, 1),
            1,
            10
        )

    layout = L

    monitor.setBackgroundColor(colors.black)
    monitor.clear()

end


local function padLeft(text, n)

    if #text >= n then
        return string.sub(text, #text - n + 1)
    end

    return string.rep(" ", n - #text) .. text

end


local function padRight(text, n)

    if #text >= n then
        return string.sub(text, 1, n)
    end

    return text .. string.rep(" ", n - #text)

end


local function writeCenterSpan(
    x1,
    x2,
    y,
    text,
    fg,
    bg
)

    local spanWidth =
        x2 - x1 + 1

    text =
        string.sub(text, 1, spanWidth)

    local x =
        x1
        +
        math.floor((spanWidth - #text) / 2)

    writeAt(x, y, text, fg, bg)

end


-- =========================================================
-- ARTIFICIAL HORIZON
-- =========================================================

local ladderAngles = {

    -30,
    -20,
    -10,

    10,
    20,
    30

}


local function drawHorizon(
    bank,
    pitch
)

    local x1 = layout.hx1
    local x2 = layout.hx2
    local top = layout.hy1
    local bottom = layout.hy2

    local regionWidth =
        x2 - x1 + 1

    local perRow =
        layout.pitchPerRow


    local centerX =
        (x1 + x2) / 2

    local centerY =
        (top + bottom) / 2


    local visualBank =
        clamp(
            bank,
            -80,
            80
        )


    local slope =
        math.tan(
            math.rad(
                -visualBank
            )
        )
        * 0.5


    local pitchOffset =
        pitch
        /
        perRow


    -- Ladder rungs grow with the horizon width.
    -- On a 15-wide monitor these are 2 / 3 / 4 like before.
    local rungs = {}

    for _, angle in ipairs(ladderAngles) do

        local k =
            math.abs(angle) / 10

        table.insert(
            rungs,
            {
                angle = angle,
                half = math.max(
                    k + 1,
                    round(regionWidth * (0.06 + 0.04 * k))
                ),
                label = tostring(math.abs(angle))
            }
        )

    end


    local showLabels =
        regionWidth >= 25


    local skyBlit =
        colors.toBlit(colors.lightBlue)

    local groundBlit =
        colors.toBlit(colors.brown)

    local whiteBlit =
        colors.toBlit(colors.white)


    local function horizonAt(x)

        return
            centerY
            +
            pitchOffset
            +
            slope
            *
            (x - centerX)

    end


    for y = top, bottom do

        local chars = {}
        local fg = {}
        local bg = {}


        for x = x1, x2 do

            local i =
                x - x1 + 1

            local horizonY =
                horizonAt(x)


            if y < horizonY then
                bg[i] = skyBlit
            else
                bg[i] = groundBlit
            end

            chars[i] = " "
            fg[i] = whiteBlit


            for _, rung in ipairs(rungs) do

                local ladderY =
                    horizonY
                    -
                    rung.angle / perRow

                if
                    math.abs(x - centerX) <= rung.half
                    and
                    round(ladderY) == y
                then

                    chars[i] =
                        rung.angle > 0
                        and "="
                        or "-"

                end

            end


            -- Always lands on exactly one row per column,
            -- so the line never vanishes between rows
            if round(horizonY) == y then
                chars[i] = "-"
            end

        end


        -- Pitch numbers next to the rungs (wide screens only)
        if showLabels then

            for _, rung in ipairs(rungs) do

                do

                    local labelX =
                        round(centerX + rung.half + 2)

                    local labelMid =
                        labelX + (#rung.label - 1) / 2

                    local labelY =
                        round(
                            horizonAt(labelMid)
                            -
                            rung.angle / perRow
                        )

                    local first =
                        labelX - x1 + 1

                    local last =
                        first + #rung.label - 1

                    -- Only draw on clear sky/ground (no overlaps)
                    local free =
                        labelY == y
                        and
                        first >= 2
                        and
                        last <= regionWidth - 1

                    if free then
                        for i = first - 1, last + 1 do
                            if chars[i] ~= " " then
                                free = false
                            end
                        end
                    end

                    if free then
                        for c = 1, #rung.label do
                            chars[first + c - 1] =
                                string.sub(rung.label, c, c)
                        end
                    end

                end

            end

        end


        monitor.setCursorPos(
            x1,
            y
        )


        monitor.blit(
            table.concat(chars),
            table.concat(fg),
            table.concat(bg)
        )

    end


    -- Aircraft symbol, wider on wider screens
    local wing =
        clamp(
            math.floor(regionWidth * 0.12),
            2,
            8
        )

    local marker =
        string.rep("-", wing)
        .. "+" ..
        string.rep("-", wing)


    writeAt(
        round(centerX - wing),
        round(centerY),
        marker,
        colors.yellow,
        colors.black
    )

end


-- =========================================================
-- BANK SCALE
-- =========================================================

local function drawBankScale(bank)

    local x1 = layout.hx1
    local x2 = layout.hx2
    local y = layout.bankRow

    local spanWidth =
        x2 - x1 + 1


    writeAt(
        x1,
        y,
        string.rep(" ", spanWidth),
        colors.white,
        colors.black
    )


    local scaleLimit =
        60


    local function scaleX(angle)

        return clamp(
            round(
                x1
                +
                ((angle + scaleLimit) / (scaleLimit * 2))
                *
                (spanWidth - 1)
            ),
            x1,
            x2
        )

    end


    local ticks = {

        {-60, "|"},
        {-45, "."},
        {-30, "|"},
        {-20, "."},
        {-10, "."},

        {0, "|"},

        {10, "."},
        {20, "."},
        {30, "|"},
        {45, "."},
        {60, "|"}

    }


    for _, tick in ipairs(ticks) do

        writeAt(
            scaleX(tick[1]),
            y,
            tick[2],
            colors.white,
            colors.black
        )

    end


    writeAt(
        scaleX(
            clamp(
                bank,
                -scaleLimit,
                scaleLimit
            )
        ),
        y,
        "^",
        colors.yellow,
        colors.black
    )

end


-- =========================================================
-- TAPES (wide layout)
-- =========================================================
--
-- side = "left"  -> numbers right-aligned, pointer ">"
-- side = "right" -> numbers left-aligned,  pointer "<"
--
-- bandColor(v) may return a background color for that value
-- (red overspeed band, brown below the runway, ...).
-- =========================================================

local function drawTape(
    x1,
    x2,
    y1,
    y2,
    value,
    step,
    side,
    minValue,
    bandColor
)

    local tapeWidth =
        x2 - x1 + 1

    local centerY =
        round((y1 + y2) / 2)

    local base =
        round(value / step) * step


    for y = y1, y2 do

        local text
        local fg
        local bg


        if y == centerY then

            local s =
                tostring(round(value))

            if side == "left" then
                text = padLeft(s, tapeWidth - 1) .. ">"
            else
                text = "<" .. padRight(s, tapeWidth - 1)
            end

            fg = colors.yellow
            bg = colors.black

        else

            local v =
                base
                +
                (centerY - y) * step

            local s =
                ""

            if not minValue or v >= minValue then
                s = tostring(v)
            end

            local band =
                bandColor and bandColor(v)

            bg = band or colors.gray
            fg = band and colors.white or colors.lightGray

            if side == "left" then
                text = padLeft(s, tapeWidth - 2) .. " -"
            else
                text = "- " .. padRight(s, tapeWidth - 2)
            end

        end


        writeAt(
            x1,
            y,
            text,
            fg,
            bg
        )

    end

end


-- =========================================================
-- PRESSURE
-- =========================================================

local function getPressureRatio(
    position
)

    local currentPressure =
        1

    local referencePressure =
        1


    local okCurrent,
          resultCurrent =
        pcall(
            aeroApi.getAirPressure,
            position
        )


    if
        okCurrent
        and
        type(resultCurrent) == "number"
        and
        resultCurrent > 0
    then

        currentPressure =
            resultCurrent

    end


    local referencePosition =
        vector.new(

            position.x,

            PRESSURE_REFERENCE_ALTITUDE,

            position.z

        )


    local okReference,
          resultReference =
        pcall(
            aeroApi.getAirPressure,
            referencePosition
        )


    if
        okReference
        and
        type(resultReference) == "number"
        and
        resultReference > 0
    then

        referencePressure =
            resultReference

    end


    return clamp(

        currentPressure
        /
        referencePressure,

        0.05,

        2

    )

end


-- =========================================================
-- FLIGHT DATA
-- =========================================================

local function getFlightData()

    local pose =
        sublevel.getLogicalPose()


    local velocity =
        sublevel.getLinearVelocity()


    local euler = {

        pose.orientation:toEuler()

    }


    local rawBank =
        math.deg(

            euler[
                BANK_EULER_AXIS
            ]

        )


    local rawPitch =
        math.deg(

            euler[
                PITCH_EULER_AXIS
            ]

        )


    local bank =
        normalizeDegrees(

            (
                rawBank
                -
                BANK_ZERO_DEG
            )

            *

            BANK_SIGN

        )


    local pitch =
        normalizeDegrees(

            (
                rawPitch
                -
                PITCH_ZERO_DEG
            )

            *

            PITCH_SIGN

        )


    local speed =
        math.sqrt(

            velocity.x * velocity.x

            +

            velocity.y * velocity.y

            +

            velocity.z * velocity.z

        )


    local horizontalSpeed =
        math.sqrt(

            velocity.x * velocity.x

            +

            velocity.z * velocity.z

        )


    local verticalSpeed =
        velocity.y


    local flightPathAngle =
        math.deg(

            atan2(

                verticalSpeed,

                horizontalSpeed

            )

        )


    local aoa =
        normalizeDegrees(

            pitch
            -
            flightPathAngle

        )


    local pressureRatio =
        getPressureRatio(
            pose.position
        )


    local effectiveSpeed =
        speed
        *
        pressureRatio


    return {

        pose =
            pose,

        altitude =
            pose.position.y,

        bank =
            bank,

        pitch =
            pitch,

        speed =
            speed,

        effectiveSpeed =
            effectiveSpeed,

        pressureRatio =
            pressureRatio,

        verticalSpeed =
            verticalSpeed,

        flightPathAngle =
            flightPathAngle,

        aoa =
            aoa

    }

end


-- =========================================================
-- WARNING STATE
-- =========================================================

local lastBank =
    -100

local lastStall =
    -100

local lastOverspeed =
    -100

local lastSinkRate =
    -100

local lastPullUp =
    -100

local lastTerrain =
    -100

local lastRetard =
    -100


local previousAGL =
    nil

local previousAirport =
    nil


local previousAltitude =
    nil

local previousAltitudeTime =
    nil

local altitudeTrendVS =
    0


local previousVerticalSpeed =
    nil

local verticalAcceleration =
    0


local lastSteepClimb =
    -100


-- =========================================================
-- WARNING LOGIC
-- =========================================================

local function updateWarnings(
    data,
    thrust
)

    local now =
        os.clock()


    -- =====================================================
    -- MOTION TREND
    -- =====================================================

    if
        previousAltitude
        and
        previousAltitudeTime
    then

        local dt =
            now
            -
            previousAltitudeTime


        if dt > 0 then

            altitudeTrendVS =
                (
                    data.altitude
                    -
                    previousAltitude
                )
                /
                dt


            if previousVerticalSpeed then

                local rawVerticalAcceleration =
                    (
                        data.verticalSpeed
                        -
                        previousVerticalSpeed
                    )
                    /
                    dt


                verticalAcceleration =
                    verticalAcceleration
                    *
                    0.75

                    +

                    rawVerticalAcceleration
                    *
                    0.25

            end

        end

    end


    previousAltitude =
        data.altitude

    previousAltitudeTime =
        now

    previousVerticalSpeed =
        data.verticalSpeed


    local descending =
        data.verticalSpeed
        <
        -0.05

        and

        altitudeTrendVS
        <
        -0.05


    -- =====================================================
    -- AIRPORT / AGL
    -- =====================================================

    local airportName,
          airport,
          airportDistance =
        getClosestAirport(
            data.pose.position
        )


    local insideAirport =
        airport

        and

        airportDistance
        <=
        airport.radius


    local agl =
        nil


    if insideAirport then

        agl =
            data.altitude
            -
            airport.elevation

    end


    -- =====================================================
    -- GROUND INHIBIT
    -- =====================================================

    local airportGroundInhibit =
        insideAirport

        and

        agl ~= nil

        and

        math.abs(agl)
        <=
        AIRPORT_GROUND_INHIBIT_HEIGHT


    -- =====================================================
    -- MOVEMENT
    -- =====================================================

    local aircraftMoving =
        data.speed
        >
        TERRAIN_MIN_SPEED

        or

        math.abs(
            data.verticalSpeed
        )
        >
        TERRAIN_MIN_VERTICAL_SPEED


    -- =====================================================
    -- TERRAIN
    -- =====================================================

    local terrainDetected =
        false

    local terrainDistance =
        nil


    -- Terrain is disabled anywhere inside airport radius.
    if
        not insideAirport

        and

        aircraftMoving
    then

        terrainDetected =
            optical.hasHit()


        if terrainDetected then

            terrainDistance =
                optical.getDistance()

        end

    end


    -- =====================================================
    -- PULL UP
    -- =====================================================

    local pullUp =
        not insideAirport

        and

        terrainDetected

        and

        terrainDistance ~= nil

        and

        terrainDistance
        <=
        PULL_UP_TERRAIN_DISTANCE


    -- =====================================================
    -- STALL ARMING
    -- =====================================================
    --
    -- IMPORTANT:
    --
    -- Do NOT even arm STALL while sitting/taking off
    -- within 10 blocks of runway elevation.
    -- =====================================================

    if
        not airportGroundInhibit

        and

        data.flightPathAngle
        >=
        STALL_CLIMB_ARM_ANGLE

        and

        data.verticalSpeed
        >
        0
    then

        lastSteepClimb =
            now

    end


    local stallArmed =
        not airportGroundInhibit

        and

        (
            now
            -
            lastSteepClimb
        )
        <=
        STALL_ARM_HOLD


    local collapsingClimb =
        verticalAcceleration
        <=
        STALL_VERTICAL_ACCEL

        and

        data.effectiveSpeed
        <=
        STALL_EFFECTIVE_SPEED


    local nearlyOutOfClimb =
        data.verticalSpeed
        <=
        STALL_LOW_VS

        and

        data.effectiveSpeed
        <=
        STALL_EFFECTIVE_SPEED


    local stall =
        data.speed
        >=
        STALL_MIN_SPEED

        and

        stallArmed

        and

        (
            collapsingClimb
            or
            nearlyOutOfClimb
        )


    -- =====================================================
    -- OVERSPEED
    -- =====================================================

    local overspeed =
        data.speed
        >=
        OVERSPEED_SPEED


    -- =====================================================
    -- SINK RATE
    -- =====================================================

    local sinkRate =
        agl

        and

        agl > 0

        and

        descending

        and

        data.verticalSpeed
        <=
        SINK_RATE_THRESHOLD

        and

        agl
        <=
        SINK_RATE_MAX_AGL


    -- =====================================================
    -- BANK ANGLE
    -- =====================================================

    local bankAngle =
        math.abs(
            data.bank
        )
        >=
        BANK_WARNING_ANGLE


    -- =====================================================
    -- RETARD
    -- =====================================================
    --
    -- This remains active even during airport ground
    -- warning inhibit because it is a landing callout.
    -- =====================================================

    local retard =
        agl

        and

        agl > 0

        and

        agl
        <=
        RETARD_AGL

        and

        descending

        and

        not thrust.off

        and

        thrust.power
        >
        RETARD_THRUST_THRESHOLD


    -- =====================================================
    -- NORMAL WARNING PRIORITY
    -- =====================================================
    --
    -- ALL normal warnings inhibited near runway elevation.
    -- =====================================================

    if not airportGroundInhibit then

        if pullUp then

            showWarning(
                "PULL UP",
                0.5,
                colors.red
            )


            if
                now
                -
                lastPullUp
                >=
                PULL_UP_REPEAT
            then

                queueSound(
                    SOUND_PULL_UP,
                    100
                )

                lastPullUp =
                    now

            end


        elseif terrainDetected then

            showWarning(
                "TERRAIN",
                0.5,
                colors.red
            )


            if
                now
                -
                lastTerrain
                >=
                TERRAIN_REPEAT
            then

                queueSound(
                    SOUND_TERRAIN,
                    95
                )

                lastTerrain =
                    now

            end


        elseif stall then

            showWarning(
                "STALL",
                0.5,
                colors.red
            )


            if
                now
                -
                lastStall
                >=
                STALL_WARNING_REPEAT
            then

                queueSound(
                    SOUND_STALL,
                    90
                )

                lastStall =
                    now

            end


        elseif overspeed then

            showWarning(
                "OVERSPEED",
                0.5,
                colors.red
            )


            if
                now
                -
                lastOverspeed
                >=
                OVERSPEED_REPEAT
            then

                queueSound(
                    SOUND_OVERSPEED,
                    85
                )

                lastOverspeed =
                    now

            end


        elseif sinkRate then

            showWarning(
                "SINK RATE",
                0.5,
                colors.orange
            )


            if
                now
                -
                lastSinkRate
                >=
                SINK_RATE_REPEAT
            then

                queueSound(
                    SOUND_SINK_RATE,
                    80
                )

                lastSinkRate =
                    now

            end


        elseif bankAngle then

            showWarning(
                "BANK ANGLE",
                0.5,
                colors.orange
            )


            if
                now
                -
                lastBank
                >=
                BANK_WARNING_REPEAT
            then

                queueSound(
                    SOUND_BANK,
                    60
                )

                lastBank =
                    now

            end

        end

    else

        -- Remove any existing normal warning text
        -- while we're on/near the runway.
        warningText =
            nil

    end


    -- =====================================================
    -- RETARD
    -- =====================================================

    if retard then

        showWarning(
            "RETARD",
            0.5,
            colors.yellow
        )


        if
            now
            -
            lastRetard
            >=
            RETARD_REPEAT
        then

            queueSound(
                SOUND_RETARD,
                20
            )

            lastRetard =
                now

        end

    end


    -- =====================================================
    -- ALTITUDE CALLOUTS
    -- =====================================================

    if insideAirport then

        if
            previousAirport
            ~=
            airportName
        then

            previousAGL =
                nil

            previousAirport =
                airportName

        end


        if
            previousAGL
            and
            descending
        then

            for _, callout in ipairs(
                ALTITUDE_CALLOUTS
            ) do

                if
                    previousAGL
                    >
                    callout.altitude

                    and

                    agl
                    <=
                    callout.altitude
                then

                    queueSound(
                        callout.sound,
                        30
                    )


                    if callout.after then

                        queueSound(
                            callout.after,
                            30
                        )

                    end

                end

            end

        end


        previousAGL =
            agl

    else

        previousAGL =
            nil

        previousAirport =
            nil

    end


    return {

        airportName =
            airportName,

        insideAirport =
            insideAirport,

        airportDistance =
            airportDistance,

        airportGroundInhibit =
            airportGroundInhibit,

        agl =
            agl,

        terrainDetected =
            terrainDetected,

        terrainDistance =
            terrainDistance,

        descending =
            descending,

        stallArmed =
            stallArmed

    }

end


-- =========================================================
-- DISPLAY
-- =========================================================

local function drawWarning(
    x1,
    x2,
    y,
    framed
)

    if
        warningText
        and
        os.clock()
        <
        warningUntil
    then

        if framed then

            -- Wide layout: solid colored banner over the horizon
            local textColor =
                warningColor == colors.red
                and colors.white
                or colors.black

            writeCenterSpan(
                x1,
                x2,
                y,
                "  " .. warningText .. "  ",
                textColor,
                warningColor
            )

        else

            clearRow(
                y,
                colors.black
            )

            writeCenter(
                y,
                warningText,
                warningColor,
                colors.black
            )

        end

    else

        warningText =
            nil

    end

end


local function drawCompact(
    data,
    thrust,
    state
)

    drawHorizon(
        data.bank,
        data.pitch
    )

    drawBankScale(
        data.bank
    )


    -- SPEED + ALTITUDE
    local speedNumber =
        tostring(round(data.speed))

    local altitudeNumber =
        tostring(round(data.altitude))

    drawPairRow(
        1,
        "SPD " .. speedNumber,
        "ALT " .. altitudeNumber,
        "S" .. speedNumber,
        "A" .. altitudeNumber
    )


    -- AGL + VERTICAL SPEED
    local aglText
    local compactAGL

    if state.agl then
        aglText = "AGL " .. tostring(round(state.agl))
        compactAGL = "G" .. tostring(round(state.agl))
    else
        aglText = "AGL --"
        compactAGL = "G--"
    end

    local vsNumber =
        string.format("%+.1f", data.verticalSpeed)

    drawPairRow(
        height - 1,
        aglText,
        "VS " .. vsNumber,
        compactAGL,
        "V" .. vsNumber
    )


    -- BANK / PITCH / RAW THRUST
    clearRow(
        height,
        colors.black
    )

    writeCenter(
        height,
        string.format(
            "B%+.0f P%+.0f T%d",
            data.bank,
            data.pitch,
            thrust.raw
        ),
        colors.white,
        colors.black
    )


    drawWarning(
        1,
        width,
        layout.warningRow,
        false
    )

end


local function drawWide(
    data,
    thrust,
    state
)

    local tapeWidth =
        layout.tapeWidth


    drawHorizon(
        data.bank,
        data.pitch
    )


    -- SPEED TAPE (left), red band at overspeed
    drawTape(
        1,
        tapeWidth,
        layout.hy1,
        layout.hy2,
        data.speed,
        SPEED_TAPE_STEP,
        "left",
        0,
        function(v)
            if v >= OVERSPEED_SPEED then
                return colors.red
            end
        end
    )


    -- ALTITUDE TAPE (right), brown band below runway
    local airport =
        state.insideAirport
        and AIRPORTS[state.airportName]

    drawTape(
        width - tapeWidth + 1,
        width,
        layout.hy1,
        layout.hy2,
        data.altitude,
        ALTITUDE_TAPE_STEP,
        "right",
        nil,
        function(v)
            if airport and v <= airport.elevation then
                return colors.brown
            end
        end
    )


    -- TOP ROW: labels + bank scale
    clearRow(
        1,
        colors.black
    )

    writeCenterSpan(1, tapeWidth, 1, "SPD", colors.lightGray, colors.black)
    writeCenterSpan(width - tapeWidth + 1, width, 1, "ALT", colors.lightGray, colors.black)

    drawBankScale(
        data.bank
    )


    -- BOTTOM ROW: thrust | bank/pitch/VS | AGL
    clearRow(
        height,
        colors.black
    )

    local thrustText =
        thrust.off
        and "THR OFF"
        or ("THR " .. thrust.raw)

    writeAt(
        1,
        height,
        thrustText,
        thrust.off and colors.red or colors.white,
        colors.black
    )


    local aglText =
        state.agl
        and ("AGL " .. tostring(round(state.agl)))
        or "AGL --"

    writeAt(
        width - #aglText + 1,
        height,
        aglText,
        colors.white,
        colors.black
    )


    local centerText =
        string.format(
            "B%+.0f  P%+.0f  VS %+.1f",
            data.bank,
            data.pitch,
            data.verticalSpeed
        )

    if
        state.insideAirport
        and
        #centerText + #state.airportName + 2
        <=
        layout.hx2 - layout.hx1 + 1
    then
        centerText =
            centerText .. "  " .. state.airportName
    end

    writeCenterSpan(
        layout.hx1,
        layout.hx2,
        height,
        centerText,
        colors.white,
        colors.black
    )


    drawWarning(
        layout.hx1,
        layout.hx2,
        layout.warningRow,
        true
    )

end


local function drawDisplay()

    local data =
        getFlightData()

    local thrust =
        decodeThrust(
            getRawThrust()
        )

    local state =
        updateWarnings(
            data,
            thrust
        )


    if layout.wide then
        drawWide(data, thrust, state)
    else
        drawCompact(data, thrust, state)
    end

end


-- =========================================================
-- MAIN LOOPS
-- =========================================================

local function displayLoop()

    computeLayout()


    while true do

        local w, h =
            monitor.getSize()

        -- Monitor grew/shrank (blocks added or removed)
        if
            w ~= layout.width
            or
            h ~= layout.height
        then
            computeLayout()
        end

        drawDisplay()

        sleep(0.05)

    end

end


parallel.waitForAny(
    displayLoop,
    audioLoop
)
