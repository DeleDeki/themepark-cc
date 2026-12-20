local IMAGE      = "image.png"   
local AUDIO      = "audio.dfpwm"  
local VOLUME     = 1.0                 
local RESOLUTION = 64               
local BACKGROUND = 0xFF000000          


local dfpwm = require("cc.audio.dfpwm")

local function log(msg)
    print(("[%s] %s"):format(textutils.formatTime(os.time(), true), msg))
end

local function readFile(path)
    local f = fs.open(path, "rb")
    if not f then error("Missing file: " .. path, 0) end
    local data = f.readAll()
    f.close()
    return data
end

local function loadImage(gpu)
    local data = readFile(IMAGE)
    local buf = gpu.newBuffer(#data)
    for i = 1, #data, 2048 do
        buf.write(string.byte(data, i, math.min(i + 2047, #data)))
    end
    local ok, img = pcall(gpu.decodeImage, buf.ref())
    buf.free()
    if not ok then error("Image decode failed (PNG only): " .. tostring(img), 0) end
    return img
end

local function run()
    local gpu = peripheral.find("tm_gpu")
    if not gpu then error("No GPU found", 0) end

    if RESOLUTION then gpu.setSize(RESOLUTION) end
    gpu.refreshSize()
    sleep(0.1)
    gpu.refreshSize()
    local W, H = gpu.getSize()

    local img = loadImage(gpu)
    local iw, ih = img.getWidth(), img.getHeight()
    local x = 1 + math.floor((W - iw) / 2)
    local y = 1 + math.floor((H - ih) / 2)
    local ref = img.ref()
    log(("Screen %dx%d, image %dx%d"):format(W, H, iw, ih))

    local speakers = { peripheral.find("speaker") }

    local function imageTask()
        while true do
            gpu.fill(BACKGROUND)
            gpu.drawImage(x, y, ref)
            gpu.sync()
            sleep(5) -- redraw now and then in case the screen chunk reloaded
        end
    end

    local function audioTask()
        if not AUDIO or #speakers == 0 then
            while true do os.pullEvent("never") end
        end
        readFile(AUDIO) -- fail early if missing
        log("Looping " .. AUDIO .. " on " .. #speakers .. " speaker(s)")
        while true do
            local decoder = dfpwm.make_decoder()
            local f = fs.open(AUDIO, "rb")
            while true do
                local chunk = f.read(16 * 1024)
                if not chunk then break end
                local pcm = decoder(chunk)
                for _, spk in ipairs(speakers) do
                    while not spk.playAudio(pcm, VOLUME) do
                        os.pullEvent("speaker_audio_empty")
                    end
                end
            end
            f.close()
        end
    end

    -- restart if a peripheral is added/removed so we pick up the new setup
    local function watchTask()
        os.pullEvent("peripheral_detach")
        error("Peripheral removed", 0)
    end

    local ok, err = pcall(parallel.waitForAny, imageTask, audioTask, watchTask)
    pcall(img.free)
    for _, spk in ipairs(speakers) do pcall(spk.stop) end
    if not ok then error(err, 0) end
end

term.clear()
term.setCursorPos(1, 1)
log("Image + audio loop starting")

while true do
    local ok, err = pcall(run)
    if err == "Terminated" then
        print("Stopped. Reboot to start again.")
        return
    end
    log("Restarting in 5s: " .. tostring(err))
    sleep(5)
end
