--============================================================================
-- Procedural Audio: generate sounds using love.sound.newSoundData
-- All context-free, no external files needed
--============================================================================

audio = {}

local sample_rate = 44100

-- Helper: generate a buffer of samples and wrap it in a Source
local function make_sound(duration_sec, generator)
    local nsamples = math.floor(sample_rate * duration_sec)
    local data = love.sound.newSoundData(nsamples, sample_rate)
    for i = 0, nsamples - 1 do
        local t = i / sample_rate
        local s = generator(t, duration_sec)
        -- Clamp
        s = math.max(-1, math.min(1, s))
        data:setSample(i, s)
    end
    return love.audio.newSource(data, "static")
end

function audio.shoot()
    local src = make_sound(0.06, function(t, dur)
        -- Quadratic decay curve is much punchier and cleaner than linear
        local env = math.max(0, 1 - t / dur)^2
        -- Rapid linear pitch drop from 1200 Hz down to 400 Hz
        local freq = 1200 - (t / dur) * 800
        return math.sin(t * freq * math.pi * 2) * env * 0.2
    end)
    src:setVolume(0.22)
    love.audio.play(src)
end

function audio.hit()
    local src = make_sound(0.1, function(t, dur)
        local env = math.max(0, 1 - t / dur)
        local noise = math.sin(t * 54321.123) * math.cos(t * 12345.678)
        return noise * env * 0.25 * (1 - t * 3)
    end)
    src:setVolume(0.5)
    love.audio.play(src)
end

function audio.kill()
    local src = make_sound(0.15, function(t, dur)
        local env = math.max(0, 1 - t / dur)
        -- Two-tone chord
        local f1 = math.sin(t * 800) * 0.3
        local f2 = math.sin(t * 1200) * 0.2
        return (f1 + f2) * env * 0.4
    end)
    src:setVolume(0.5)
    love.audio.play(src)
end

function audio.level_up()
    local src = make_sound(0.3, function(t, dur)
        local env = math.max(0, 1 - t / dur)
        -- Ascending tone
        local freq = 400 + (t / dur) * 800
        return math.sin(t * freq * math.pi * 2) * env * 0.3
            + math.sin(t * freq * 1.5 * math.pi * 2) * env * 0.15
    end)
    src:setVolume(0.6)
    love.audio.play(src)
end

function audio.damage()
    local src = make_sound(0.15, function(t, dur)
        local env = math.max(0, 1 - t / dur)
        local noise = math.sin(t * 43210.987) * math.cos(t * 98765.432)
        -- Low buzz
        local buzz = math.sin(t * 80) * 0.4
        return (noise * 0.3 + buzz) * env * 0.35
    end)
    src:setVolume(0.6)
    love.audio.play(src)
end

function audio.boss_warning()
    local src = make_sound(0.8, function(t, dur)
        local env = math.max(0, 1 - t / dur)
        -- Deep pulsing tone
        local pulse = 0.5 + 0.5 * math.sin(t * 6)
        local freq = 80 + (t / dur) * 120
        return math.sin(t * freq * math.pi * 2) * env * pulse * 0.4
    end)
    src:setVolume(0.7)
    love.audio.play(src)
end

function audio.pickup()
    local src = make_sound(0.12, function(t, dur)
        local env = math.max(0, 1 - t / dur)
        local freq = 1000 + (t / dur) * 500
        return math.sin(t * freq * math.pi * 2) * env * 0.25
    end)
    src:setVolume(0.4)
    love.audio.play(src)
end

function audio.victory()
    local src = make_sound(0.5, function(t, dur)
        local env = math.max(0, 1 - t / dur)
        local f1 = math.sin(t * 523 * math.pi * 2) * 0.3
        local f2 = math.sin(t * 659 * math.pi * 2) * 0.2
        local f3 = math.sin(t * 784 * math.pi * 2) * 0.15
        return (f1 + f2 + f3) * env * 0.4
    end)
    src:setVolume(0.5)
    love.audio.play(src)
end

return audio
