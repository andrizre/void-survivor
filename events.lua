--============================================================================
-- Void Events: random world events that trigger during gameplay
--============================================================================

Events = {
    active = false,
    event_type = nil,
    timer = 0,
    duration = 0,
    cooldown = 0,
    -- Meteor
    meteors = {},
    meteor_timer = 0,
    -- XP Rain
    xp_rain_timer = 0,
    xp_rain_interval = 0,
}

function Events.init()
    Events.active = false
    Events.event_type = nil
    Events.timer = 0
    Events.duration = 0
    Events.cooldown = 25 + math.random(20)  -- First event after 25-45s
    Events.meteors = {}
    Events.meteor_timer = 0
    Events.xp_rain_timer = 0
    Events.xp_rain_interval = 0
end

function Events.trigger_random()
    local event_types = {"meteor", "xp_rain", "healing_spring", "void_rush"}
    Events.event_type = event_types[math.random(#event_types)]
    Events.active = true

    if Events.event_type == "meteor" then
        Events.duration = 4.0
        Events.meteors = {}
        Events.meteor_timer = 0
        Game.setMessage("METEOR STORM!", 2.0)
    elseif Events.event_type == "xp_rain" then
        Events.duration = 5.0
        Events.xp_rain_timer = 0
        Events.xp_rain_interval = 0.15
        Game.setMessage("XP RAIN!", 2.0)
    elseif Events.event_type == "healing_spring" then
        Events.duration = 5.0
        Game.setMessage("HEALING SPRING!", 2.0)
    elseif Events.event_type == "void_rush" then
        Events.duration = 8.0
        Game.setMessage("VOID RUSH!", 2.0)
    end

    Events.timer = 0
end

function Events.update(dt)
    -- Cooldown timer for next event
    if not Events.active then
        Events.cooldown = Events.cooldown - dt
        if Events.cooldown <= 0 and Game.state == "playing" then
            Events.trigger_random()
        end
        return
    end

    Events.timer = Events.timer + dt

    if Events.event_type == "meteor" then
        Events.update_meteors(dt)
    elseif Events.event_type == "xp_rain" then
        Events.update_xp_rain(dt)
    elseif Events.event_type == "healing_spring" then
        -- Rapid healing
        if Player.active then
            Player.heal(2 * dt * 60)  -- ~120 HP over 5 seconds
            -- Visual particles
            if math.random() < 0.3 then
                Particles.emit_spark(
                    Player.x + (math.random() - 0.5) * 40,
                    Player.y + (math.random() - 0.5) * 40,
                    {0.2, 1, 0.3}, 2, 60
                )
            end
        end
    elseif Events.event_type == "void_rush" then
        -- Enemies spawn faster (handled in wave spawning logic via flag)
        -- This is checked in Game.update_waves
    end

    -- Check if event duration expired
    if Events.timer >= Events.duration then
        Events.active = false
        Events.event_type = nil
        Events.cooldown = 25 + math.random(20)  -- 25-45 seconds until next event
    end
end

function Events.update_meteors(dt)
    -- Spawn meteors
    Events.meteor_timer = Events.meteor_timer - dt
    if Events.meteor_timer <= 0 then
        Events.meteor_timer = 0.3 + math.random() * 0.4
        -- Spawn meteor at random position above screen
        local mx = (math.random() - 0.5) * Game.world_w * 1.2
        local my = -Game.world_h / 2 - 50
        local target_x = (math.random() - 0.5) * Game.world_w * 0.8
        local target_y = (math.random() - 0.5) * Game.world_h * 0.8
        table.insert(Events.meteors, {
            x = mx, y = my,
            target_x = target_x,
            target_y = target_y,
            speed = 400 + math.random() * 200,
            size = 6 + math.random() * 4,
            life = 2.0,
            trail = {},
        })
    end

    -- Update meteors
    for i = #Events.meteors, 1, -1 do
        local m = Events.meteors[i]
        local dx = m.target_x - m.x
        local dy = m.target_y - m.y
        local dist = math.sqrt(dx * dx + dy * dy)
        if dist > 0 then
            local step = m.speed * dt
            m.x = m.x + (dx / dist) * step
            m.y = m.y + (dy / dist) * step
        end

        -- Trail
        table.insert(m.trail, {x = m.x, y = m.y, life = 0.3})
        for j = #m.trail, 1, -1 do
            m.trail[j].life = m.trail[j].life - dt
            if m.trail[j].life <= 0 then table.remove(m.trail, j) end
        end

        -- Damage enemies near meteor
        for _, e in ipairs(Enemies) do
            if e.active then
                local ed = math.sqrt((e.x - m.x)^2 + (e.y - m.y)^2)
                if ed < m.size + e.size + 10 then
                    e:take_damage(25, "physical")
                end
            end
        end

        -- Damage player if too close
        if Player.active then
            local pd = math.sqrt((Player.x - m.x)^2 + (Player.y - m.y)^2)
            if pd < m.size + Player.size + 5 then
                Player.take_damage(15, "physical")
            end
        end

        -- Impact when reaching target or dying
        m.life = m.life - dt
        if m.life <= 0 or dist < 20 then
            Particles.emit_death(m.x, m.y, {1, 0.6, 0.2})
            Camera.shake(4)
            table.remove(Events.meteors, i)
        end
    end
end

function Events.update_xp_rain(dt)
    Events.xp_rain_timer = Events.xp_rain_timer + dt
    if Events.xp_rain_timer >= Events.xp_rain_interval then
        Events.xp_rain_timer = 0
        -- Spawn XP orb at random position near player
        local px = Player.x + (math.random() - 0.5) * 400
        local py = Player.y + (math.random() - 0.5) * 400
        Collectibles.spawn_xp(px, py, 5, {0.6, 1.0, 0.6}, 200)
    end
end

function Events.draw()
    if not Events.active then return end

    -- Draw meteors
    if Events.event_type == "meteor" then
        for _, m in ipairs(Events.meteors) do
            -- Trail
            for _, t in ipairs(m.trail) do
                local alpha = t.life / 0.3 * 0.5
                love.graphics.setColor(1, 0.6, 0.2, alpha)
                love.graphics.circle("fill", t.x, t.y, m.size * 0.5)
            end
            -- Meteor body
            love.graphics.setColor(1, 0.7, 0.3, 0.9)
            love.graphics.circle("fill", m.x, m.y, m.size)
            love.graphics.setColor(1, 1, 0.5, 0.6)
            love.graphics.circle("fill", m.x, m.y, m.size * 0.6)
            -- Glow
            love.graphics.setColor(1, 0.5, 0.1, 0.2)
            love.graphics.circle("fill", m.x, m.y, m.size * 3)
        end
    end

    -- Event indicator on HUD (drawn in screen space after camera release)
end

function Events.draw_hud()
    if not Events.active then return end

    local sw, sh = love.graphics.getDimensions()
    local remaining = math.max(0, Events.duration - Events.timer)
    local event_name = ""
    local event_color = {1, 1, 1, 1}

    if Events.event_type == "meteor" then
        event_name = "METEOR STORM"
        event_color = {1, 0.5, 0.2, 1}
    elseif Events.event_type == "xp_rain" then
        event_name = "XP RAIN"
        event_color = {0.6, 1, 0.6, 1}
    elseif Events.event_type == "healing_spring" then
        event_name = "HEALING SPRING"
        event_color = {0.2, 1, 0.3, 1}
    elseif Events.event_type == "void_rush" then
        event_name = "VOID RUSH"
        event_color = {0.8, 0.3, 1, 1}
    end

    -- Top-center event banner
    local y = sh * 0.12
    love.graphics.setColor(event_color[1], event_color[2], event_color[3], 0.6 + 0.3 * math.sin(love.timer.getTime() * 3))
    love.graphics.setFont(ui.fonts.medium)
    love.graphics.printf(event_name, 0, y, sw, "center")

    love.graphics.setFont(ui.fonts.small)
    love.graphics.setColor(1, 1, 1, 0.5)
    love.graphics.printf(string.format("%.1f", remaining) .. "s", 0, y + 28, sw, "center")
end

-- Check if void_rush is active (called by wave logic)
function Events.is_void_rush()
    return Events.active and Events.event_type == "void_rush"
end

return Events
