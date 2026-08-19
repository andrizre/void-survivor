--============================================================================
-- Game state manager — core loop
--============================================================================

Game = {
    state = "menu",     -- menu, playing, paused, gameover, upgrade
    wave = 0,
    wave_state = "rest",  -- spawning, active, rest
    rest_timer = 0,
    spawn_timer = 0,
    enemies_to_spawn = 0,
    world_w = 2000,
    world_h = 2000,
    damage_numbers = {},
    message_text = "",
    message_timer = 0,
    highest_wave = 0,
    game_timer = 0,
}

function Game.init()
    Camera.init()
    ui.init()
    Player.init()
    ScreenEffects.init()
    Events.init()
    -- Clear arrays in-place (preserve module methods)
    local function clear_array(t)
        for i = #t, 1, -1 do t[i] = nil end
    end
    clear_array(Enemies)
    clear_array(Projectiles)
    clear_array(Collectibles)
    Particles.systems = {}
    Boss.active = false
    Boss.current = nil
    Game.damage_numbers = {}
    Game.wave = 0
    Game.wave_state = "rest"
    Game.game_timer = 0
    Game.state = "menu"
    ui.state = "menu"
    OrbitalBlades = {}
    -- Reset meta progress
    CONFIG.meta.shards = CONFIG.meta.shards or 0

    love.graphics.setBackgroundColor(0.04, 0.02, 0.08)
    Game.setMessage("Welcome to Void Survivor", 2.5)
end

function Game.reset()
    Player.init()
    local function clear_array(t)
        for i = #t, 1, -1 do t[i] = nil end
    end
    clear_array(Enemies)
    clear_array(Projectiles)
    clear_array(Collectibles)
    Particles.systems = {}
    Boss.active = false
    Boss.current = nil
    OrbitalBlades = {}
    Game.damage_numbers = {}
    Game.wave = 0
    Game.wave_state = "rest"
    Game.rest_timer = 2.0
    Game.game_timer = 0
    Game.state = "playing"
    ui.state = "playing"
    game_started = true
    ScreenEffects.init()
    Events.init()

    -- Apply meta upgrades
    for id, up in pairs(CONFIG.meta.upgrades) do
        for _ = 1, up.level do
            up.apply()
        end
    end

    -- Give starting weapon
    local starter = Weapons.create_instance(1)
    if starter then
        table.insert(Player.weapon_slots, starter)
    end

    Game.setMessage("Wave 1 incoming!", 2.0)
end

function Game.setMessage(text, duration)
    Game.message_text = text
    Game.message_timer = duration or 2.0
end

function Game.add_damage_number(x, y, value, color)
    table.insert(Game.damage_numbers, {
        x = x, y = y,
        text = tostring(value),
        color = color,
        life = CONFIG.dmg_number.duration,
        max_life = CONFIG.dmg_number.duration,
    })
end

function Game.update(dt)
    -- Update particles everywhere
    Particles.update(dt)

    -- Update screen effects always (even if paused/gameover)
    if ScreenEffects and ScreenEffects.update then
        ScreenEffects.update(dt)
    end

    if ui.state == "menu" or ui.state == "forge" then
        return
    end

    if Game.state == "gameover" then
        return
    end

    if Game.state == "paused" then
        return
    end

    if Game.state == "upgrade" then
        return
    end

    -- Check for level-up trigger
    if Player.leveled_up then
        Player.leveled_up = false
        if Player.can_level() then
            Upgrades.generate_choices(CONFIG.upgrade.cards)
            Game.state = "upgrade"
            -- Level up burst & sound
            if ScreenEffects and ScreenEffects.level_up_burst then
                ScreenEffects.level_up_burst()
            end
            if audio and audio.level_up then
                audio.level_up()
            end
            return
        end
    end

    Game.game_timer = Game.game_timer + dt
    Game.message_timer = math.max(0, Game.message_timer - dt)

    -- Update void events
    if Events and Events.update then
        Events.update(dt)
    end

    -- Update player
    Player.update(dt)

    -- Update weapons
    Weapons.update_weapons(dt)

    -- Update enemies
    Enemies.update(dt)

    -- Update projectiles
    Projectiles.update(dt)

    -- Update collectibles
    Collectibles.update(dt)

    -- Update boss
    Boss.update(dt)

    -- Update camera
    Camera.update(dt)

    -- Update damage numbers
    for i = #Game.damage_numbers, 1, -1 do
        local dn = Game.damage_numbers[i]
        dn.life = dn.life - dt
        dn.y = dn.y - CONFIG.dmg_number.rise_speed * dt
        if dn.life <= 0 then
            table.remove(Game.damage_numbers, i)
        end
    end

    -- Wave logic
    Game.update_waves(dt)

    -- Check death
    if not Player.active and Game.state ~= "gameover" then
        Game.state = "gameover"
        ui.state = "gameover"
    end
end

function Game.update_waves(dt)
    if Game.wave_state == "rest" then
        Game.rest_timer = Game.rest_timer - dt
        if Game.rest_timer <= 0 then
            Game.start_wave()
        end
    elseif Game.wave_state == "spawning" then
        Game.spawn_timer = Game.spawn_timer - dt
        if Game.spawn_timer <= 0 and Game.enemies_to_spawn > 0 then
            Game.spawn_enemy()
            Game.enemies_to_spawn = Game.enemies_to_spawn - 1
            local interval = CONFIG.waves.spawn_interval
            if Events and Events.is_void_rush() then
                interval = interval * 0.5 -- 2x faster spawn
            end
            if Game.wave > 10 then
                interval = interval * 0.8
            end
            Game.spawn_timer = interval
        end
        -- Check if done spawning
        if Game.enemies_to_spawn <= 0 then
            Game.wave_state = "active"
        end
    elseif Game.wave_state == "active" then
        -- Check if all enemies dead (and boss if applicable)
        local has_enemies = false
        for _, e in ipairs(Enemies) do
            if e.active then has_enemies = true; break end
        end
        local boss_alive = Boss.active and Boss.current and Boss.current.active

        if not has_enemies and not boss_alive then
            Game.wave_complete()
        end
    end
end

function Game.start_wave()
    Game.wave = Game.wave + 1
    local is_boss_wave = Game.wave % CONFIG.waves.boss_every == 0

    if is_boss_wave then
        Game.wave_state = "active"
        Boss.spawn(Game.wave)
        -- Also spawn some minions with boss
        Game.enemies_to_spawn = 3 + math.floor(Game.wave / CONFIG.waves.boss_every) * 2
        Game.spawn_timer = 0.5
        Game.wave_state = "spawning"
    else
        local enemy_count = CONFIG.waves.base_enemies
            + Game.wave * CONFIG.waves.enemies_per_wave
        Game.enemies_to_spawn = math.min(enemy_count, 80)
        Game.wave_state = "spawning"
        Game.spawn_timer = 0.2
    end

    Game.setMessage("Wave " .. Game.wave .. "!", 1.5)
end

function Game.spawn_enemy()
    if not Player.active then return end

    -- Spawn at map edge, away from player
    local side = math.random(4)
    local sx, sy
    local margin = 30

    if side == 1 then
        sx = -Game.world_w/2 + margin
        sy = (math.random() - 0.5) * Game.world_h * 0.8
    elseif side == 2 then
        sx = Game.world_w/2 - margin
        sy = (math.random() - 0.5) * Game.world_h * 0.8
    elseif side == 3 then
        sx = (math.random() - 0.5) * Game.world_w * 0.8
        sy = -Game.world_h/2 + margin
    else
        sx = (math.random() - 0.5) * Game.world_w * 0.8
        sy = Game.world_h/2 - margin
    end

    -- Choose enemy type based on wave
    local types = {"drone"}
    if Game.wave >= 2 then table.insert(types, "phantom") end
    if Game.wave >= 3 then table.insert(types, "spitter") end
    if Game.wave >= 4 then table.insert(types, "flanker") end
    if Game.wave >= 4 then table.insert(types, "stalker") end
    if Game.wave >= 5 then table.insert(types, "brute") end
    if Game.wave >= 8 then table.insert(types, "shielder") end

    -- Higher waves: more dangerous types
    if Game.wave > 10 then
        for _ = 1, 3 do table.insert(types, "brute") end
        for _ = 1, 2 do table.insert(types, "spitter") end
    end

    local etype = types[math.random(#types)]
    -- Clean up "flanker" -> "stalker" (they're the same)
    if etype == "flanker" then etype = "stalker" end

    Enemies.spawn(etype, sx, sy, Game.wave)
end

function Game.wave_complete()
    if Game.state ~= "playing" then return end
    Game.wave_state = "rest"
    Game.rest_timer = CONFIG.waves.rest_time

    -- Bonus XP for clearing wave
    local bonus_xp = 5 + Game.wave * 2
    Player.add_exp(bonus_xp)

    Game.setMessage("Wave " .. Game.wave .. " cleared! +" .. bonus_xp .. " XP", 2.0)
end

function Game.draw()
    if ui.state == "menu" then
        ui.draw_menu()
        Particles.draw()
        return
    elseif ui.state == "forge" then
        ui.draw_forge()
        return
    end

    -- Start camera for world drawing
    Camera.apply()

    -- Draw world background
    Game.draw_world()

    -- Draw collectibles
    Collectibles.draw()

    -- Draw enemies
    Enemies.draw()

    -- Draw boss
    Boss.draw()

    -- Draw projectiles
    Projectiles.draw()

    -- Draw orbital blades
    Weapons.draw_orbital()

    -- Draw player
    Player.draw()

    -- Draw damage numbers
    for _, dn in ipairs(Game.damage_numbers) do
        local max_life = dn.max_life or CONFIG.dmg_number.duration
        local alpha = math.max(0, dn.life / max_life)
        love.graphics.setColor(dn.color[1], dn.color[2], dn.color[3], alpha)
        love.graphics.printf(dn.text, dn.x - 25, dn.y, 50, "center")
    end

    -- Draw particles (in world space)
    Particles.draw()

    -- Draw active world events (like meteors)
    if Events and Events.draw then
        Events.draw()
    end

    Camera.release()

    -- Draw UI overlay (screen space)
    if ui.state == "playing" then
        ui.draw_hud()
        ui.draw_message()
        ui.draw_minimap()
    end

    -- Draw upgrade menu
    if Game.state == "upgrade" or ui.state == "upgrade" then
        Upgrades.draw()
    end

    -- Draw pause
    if Game.state == "paused" then
        ui.draw_pause()
    end

    -- Draw screen effects (screen space)
    ScreenEffects.draw()

    -- Draw events (screen space HUD)
    if ui.state == "playing" then
        Events.draw_hud()
    end

    -- Draw game over
    if Game.state == "gameover" then
        ui.draw_gameover()
    end
end

function Game.draw_world()
    local hw = Game.world_w / 2
    local hh = Game.world_h / 2

    -- Background grid
    love.graphics.setColor(0.08, 0.04, 0.12, 1)
    love.graphics.rectangle("fill", -hw, -hh, Game.world_w, Game.world_h)

    -- Grid lines
    love.graphics.setColor(0.12, 0.06, 0.18, 0.5)
    local grid_size = 80
    for x = -hw, hw, grid_size do
        love.graphics.line(x, -hh, x, hh)
    end
    for y = -hh, hh, grid_size do
        love.graphics.line(-hw, y, hw, y)
    end

    -- Ambient particles in world
    local t = love.timer.getTime()
    love.graphics.setColor(0.3, 0.1, 0.5, 0.08)
    for i = 1, 20 do
        local px = (math.sin(t * 0.15 + i * 3.7) * 0.5) * Game.world_w * 0.8
        local py = (math.cos(t * 0.12 + i * 5.3) * 0.5) * Game.world_h * 0.8
        love.graphics.circle("fill", px, py, 2 + math.sin(t + i) * 0.5)
    end

    -- Border
    Camera.draw_border(Game.world_w, Game.world_h)

    -- Danger zone pulse near edges (wave dependent)
    if Game.wave > 0 then
        local pulse = 0.05 + 0.03 * math.sin(t * 2)
        love.graphics.setColor(0.5, 0.05, 0.05, pulse)
        love.graphics.rectangle("fill", -hw, -hh, Game.world_w, 20)
        love.graphics.rectangle("fill", -hw, hh - 20, Game.world_w, 20)
        love.graphics.rectangle("fill", -hw, -hh, 20, Game.world_h)
        love.graphics.rectangle("fill", hw - 20, -hh, 20, Game.world_h)
    end
end

function Game.keypressed(key)
    if key == "f11" or key == "f" then
        local fs = not love.window.getFullscreen()
        love.window.setFullscreen(fs)
        return
    end

    if ui.state == "menu" then
        if key == "return" or key == "space" then
            Game.reset()
        end
        return
    end

    if ui.state == "forge" then
        if key == "escape" then
            ui.state = "menu"
        end
        return
    end

    if Game.state == "gameover" then
        if key == "return" or key == "space" then
            Game.reset()
        elseif key == "escape" then
            Game.init()
            ui.state = "menu"
        end
        return
    end

    if Upgrades.active then
        if Upgrades.keypressed(key) then return end
    end

    if key == "escape" then
        if Game.state == "paused" then
            Game.state = "playing"
        elseif Game.state == "playing" then
            Game.state = "paused"
        end
        return
    end

    if key == "r" and Game.state == "paused" then
        Game.reset()
        return
    end

    if key == "q" and Game.state == "paused" then
        Game.init()
        ui.state = "menu"
        return
    end
end

function Game.mousepressed(x, y, button)
    if ui.state == "menu" then
        local sw, sh = ui.res_x, ui.res_y

        -- Play Button (START GAME)
        local bx, by, bw, bh = sw/2 - 100, sh * 0.46, 200, 45
        if x >= bx and x <= bx + bw and y >= by and y <= by + bh then
            Game.reset()
            return
        end

        -- Void Forge Button
        local fx, fy, fw, fh = sw/2 - 100, sh * 0.54, 200, 45
        if x >= fx and x <= fx + fw and y >= fy and y <= fy + fh then
            ui.state = "forge"
            return
        end
        return
    end

    if ui.state == "forge" then
        local sw, sh = ui.res_x, ui.res_y

        -- Back Button
        local bx, by, bw, bh = sw/2 - 80, sh * 0.76, 160, 45
        if x >= bx and x <= bx + bw and y >= by and y <= by + bh then
            ui.state = "menu"
            return
        end

        -- Upgrade purchases
        local up_keys = {"max_hp", "speed", "damage", "magnet", "regen"}
        local card_w = 190
        local card_h = 160
        local gap = 20

        for i, key in ipairs(up_keys) do
            local up = CONFIG.meta.upgrades[key]
            local cx, cy
            if i <= 3 then
                local total_w = 3 * card_w + 2 * gap
                local start_x = (sw - total_w) / 2
                cx = start_x + (i - 1) * (card_w + gap)
                cy = sh * 0.22
            else
                local total_w = 2 * card_w + 1 * gap
                local start_x = (sw - total_w) / 2
                cx = start_x + (i - 4) * (card_w + gap)
                cy = sh * 0.50
            end

            local btn_y = cy + 110
            local btn_h = 35
            local btn_w = card_w - 30
            local btn_x = cx + 15

            if x >= btn_x and x <= btn_x + btn_w and y >= btn_y and y <= btn_y + btn_h then
                local cost = up.cost * (1 + up.level * 0.5)
                if up.level < up.max_level and CONFIG.meta.shards >= cost then
                    CONFIG.meta.shards = CONFIG.meta.shards - cost
                    up.level = up.level + 1
                    if audio and audio.victory then audio.victory() end
                else
                    if audio and audio.damage then audio.damage() end -- Buzz noise for fail
                end
                return
            end
        end
        return
    end

    if Game.state == "gameover" then
        local sw, sh = ui.res_x, ui.res_y

        -- Play Again
        local bx, by, bw, bh = sw/2 - 210, sh * 0.66, 200, 48
        if x >= bx and x <= bx + bw and y >= by and y <= by + bh then
            Game.reset()
            return
        end

        -- Main Menu
        local mx, my, mw, mh = sw/2 + 10, sh * 0.66, 200, 48
        if x >= mx and x <= mx + mw and y >= my and y <= my + mh then
            Game.init()
            ui.state = "menu"
            return
        end
        return
    end

    if Upgrades.active then
        Upgrades.mousepressed(x, y, button)
        return
    end
end

return Game
