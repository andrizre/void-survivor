--============================================================================
-- Screen Effects: flashes, vignettes, low-HP warnings, level-up bursts
--============================================================================

ScreenEffects = {
    flash = { alpha = 0, duration = 0 },
    level_up = { alpha = 0, duration = 0 },
    vignette = { alpha = 0, target_alpha = 0 },
    low_hp = { alpha = 0, pulse = 0 },
}

function ScreenEffects.init()
    ScreenEffects.flash = { alpha = 0, duration = 0 }
    ScreenEffects.level_up = { alpha = 0, duration = 0 }
    ScreenEffects.vignette = { alpha = 0, target_alpha = 0 }
    ScreenEffects.low_hp = { alpha = 0, pulse = 0 }
end

-- Call from anywhere to trigger a white flash
function ScreenEffects.flash_screen(duration)
    duration = duration or 0.15
    ScreenEffects.flash.alpha = 0.35 -- Reduced from 1.0 to prevent blinding flashes
    ScreenEffects.flash.duration = duration
end

-- Trigger level-up golden burst
function ScreenEffects.level_up_burst()
    ScreenEffects.level_up.alpha = 0.6
    ScreenEffects.level_up.duration = 0.5
end

function ScreenEffects.update(dt)
    -- Flash decay
    if ScreenEffects.flash.alpha > 0 then
        ScreenEffects.flash.alpha = math.max(0, ScreenEffects.flash.alpha - dt / ScreenEffects.flash.duration)
    end

    -- Level-up glow decay
    if ScreenEffects.level_up.alpha > 0 then
        ScreenEffects.level_up.alpha = math.max(0, ScreenEffects.level_up.alpha - dt / ScreenEffects.level_up.duration)
    end

    -- Vignette: intensifies when HP is low
    if Player and Player.active then
        local hp_frac = Player.hp / Player.max_hp
        ScreenEffects.vignette.target_alpha = math.max(0, (1 - hp_frac * 1.5) * 0.5)
        ScreenEffects.vignette.alpha = ScreenEffects.vignette.alpha
            + (ScreenEffects.vignette.target_alpha - ScreenEffects.vignette.alpha) * 3 * dt

        -- Low HP warning pulse
        if hp_frac < 0.3 then
            ScreenEffects.low_hp.pulse = ScreenEffects.low_hp.pulse + dt * 4
            ScreenEffects.low_hp.alpha = 0.3 + 0.3 * math.sin(ScreenEffects.low_hp.pulse)
        else
            ScreenEffects.low_hp.alpha = math.max(0, ScreenEffects.low_hp.alpha - dt * 2)
        end
    else
        ScreenEffects.vignette.alpha = math.max(0, ScreenEffects.vignette.alpha - dt * 2)
        ScreenEffects.low_hp.alpha = math.max(0, ScreenEffects.low_hp.alpha - dt * 2)
    end
end

function ScreenEffects.draw()
    local sw, sh = love.graphics.getDimensions()

    -- White flash overlay
    if ScreenEffects.flash.alpha > 0.01 then
        love.graphics.setColor(1, 1, 1, ScreenEffects.flash.alpha)
        love.graphics.rectangle("fill", 0, 0, sw, sh)
    end

    -- Level-up golden glow
    if ScreenEffects.level_up.alpha > 0.01 then
        local a = ScreenEffects.level_up.alpha
        love.graphics.setColor(1, 0.85, 0.3, a * 0.3)
        love.graphics.rectangle("fill", 0, 0, sw, sh)

        -- Golden border flash
        love.graphics.setColor(1, 0.8, 0.2, a * 0.6)
        love.graphics.setLineWidth(4)
        love.graphics.rectangle("line", 10, 10, sw - 20, sh - 20, 6)
        love.graphics.setLineWidth(1)
    end

    -- Vignette (dark edges)
    if ScreenEffects.vignette.alpha > 0.01 then
        local a = ScreenEffects.vignette.alpha
        -- Draw four dark rectangles along edges
        love.graphics.setColor(0, 0, 0, a)
        local vw = sw * 0.15
        local vh = sh * 0.15
        -- Top
        love.graphics.rectangle("fill", 0, 0, sw, vh)
        -- Bottom
        love.graphics.rectangle("fill", 0, sh - vh, sw, vh)
        -- Left
        love.graphics.rectangle("fill", 0, 0, vw, sh)
        -- Right
        love.graphics.rectangle("fill", sw - vw, 0, vw, sh)
        -- Corner rings for atmosphere
        love.graphics.setColor(0.2, 0.05, 0.3, a * 0.3)
        love.graphics.circle("fill", vw, vh, vw * 0.5)
        love.graphics.circle("fill", sw - vw, vh, vw * 0.5)
        love.graphics.circle("fill", vw, sh - vh, vw * 0.5)
        love.graphics.circle("fill", sw - vw, sh - vh, vw * 0.5)
    end

    -- Low HP red pulse border
    if ScreenEffects.low_hp.alpha > 0.01 then
        local a = ScreenEffects.low_hp.alpha
        love.graphics.setColor(1, 0.1, 0.1, a)
        love.graphics.setLineWidth(3)
        love.graphics.rectangle("line", 5, 5, sw - 10, sh - 10, 4)
        love.graphics.setLineWidth(1)

        -- Screen tint
        love.graphics.setColor(1, 0, 0, a * 0.06)
        love.graphics.rectangle("fill", 0, 0, sw, sh)
    end
end

return ScreenEffects
