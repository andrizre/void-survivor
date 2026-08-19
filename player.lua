--============================================================================
-- Player
--============================================================================

Player = {}

function Player.init()
    Player.x = 0
    Player.y = 0
    Player.hp = CONFIG.player.max_hp
    Player.leveled_up = false
    Player.max_hp = CONFIG.player.max_hp
    Player.speed = CONFIG.player.speed
    Player.size = CONFIG.player.size
    Player.iframes = 0
    Player.active = true
    Player.level = 1
    Player.exp = 0
    Player.exp_to_next = 20
    Player.kills = 0
    Player.damage_mult = 1.0
    Player.attack_speed_mult = 1.0
    Player.area_mult = 1.0
    Player.projectile_speed_mult = 1.0
    Player.pierce_bonus = 0
    Player.magnet_bonus = 0
    Player.regen_timer = 0
    Player.dodge_chance = 0
    Player.lifesteal = 0
    Player.armor = 0
    Player.thorns = 0
    Player.move_angle = nil
    Player.weapon_slots = {}
    Player.invincible = false
    -- Meta-progression run stats
    Player.void_shards = 0
    Player.bosses_killed_this_run = 0
    -- Visual trail
    Player.trail = {}
    Player.trail_timer = 0
end

function Player.can_level()
    return Player.level < 100
end

function Player.add_exp(amount)
    Player.exp = Player.exp + amount
    local leveled = false
    while Player.exp >= Player.exp_to_next and Player.can_level() do
        Player.exp = Player.exp - Player.exp_to_next
        Player.level = Player.level + 1
        Player.exp_to_next = math.floor(20 * (1 + Player.level * 0.25))
        Player.hp = math.min(Player.max_hp, Player.hp + 10)
        leveled = true
    end
    if leveled then
        Particles.emit_level_up(Player.x, Player.y)
        Camera.shake(4)
        Player.leveled_up = true
    end
    return leveled
end

function Player.take_damage(amount, dmg_type)
    if Player.iframes > 0 or not Player.active then return end

    -- Dodge check
    if Player.dodge_chance > 0 and math.random() < Player.dodge_chance then
        Particles.emit_text_popup(Player.x, Player.y - 20, "DODGE", {0.6, 0.8, 1, 1})
        return
    end

    -- Armor reduction
    local effective_damage = math.max(1, amount * (100 / (100 + Player.armor * 10)))

    Player.hp = Player.hp - effective_damage
    Player.iframes = CONFIG.player.iframes
    Camera.shake(6)
    Particles.emit_ring(Player.x, Player.y, {1, 0.2, 0.2}, 12)

    -- Play damage sound
    if audio and audio.damage then
        audio.damage()
    end

    -- Trigger screen flash effect
    if ScreenEffects and ScreenEffects.flash_screen then
        ScreenEffects.flash_screen(0.15)
    end

    -- Damage number on player
    Game.add_damage_number(Player.x, Player.y - Player.size - 10, math.floor(effective_damage), {1,0.2,0.2,1})

    if Player.hp <= 0 then
        Player.hp = 0
        Player.active = false
        Particles.emit_death(Player.x, Player.y, {0.6, 0.1, 0.8})
        Camera.shake(12)
    end
end

function Player.heal(amount)
    local old = Player.hp
    Player.hp = math.min(Player.max_hp, Player.hp + amount)
    local healed = Player.hp - old
    if healed > 0 then
        Particles.emit_text_popup(Player.x, Player.y - 20, "+"..math.floor(healed).." HP", {0.2, 1, 0.3, 1})
    end
end

function Player.update(dt)
    if not Player.active then return end

    -- Movement
    local dx, dy = 0, 0
    if love.keyboard.isDown("w") or love.keyboard.isDown("up") then dy = -1 end
    if love.keyboard.isDown("s") or love.keyboard.isDown("down") then dy = 1 end
    if love.keyboard.isDown("a") or love.keyboard.isDown("left") then dx = -1 end
    if love.keyboard.isDown("d") or love.keyboard.isDown("right") then dx = 1 end

    -- Normalise diagonal movement
    if dx ~= 0 and dy ~= 0 then
        local inv = 1 / math.sqrt(2)
        dx, dy = dx * inv, dy * inv
    end

    if dx ~= 0 or dy ~= 0 then
        Player.move_angle = math.atan2(dy, dx)
    end

    local spd = Player.speed * dt
    Player.x = Player.x + dx * spd
    Player.y = Player.y + dy * spd

    -- World boundary clamp
    local half_w = Game.world_w / 2 - Player.size
    local half_h = Game.world_h / 2 - Player.size
    Player.x = math.max(-half_w, math.min(half_w, Player.x))
    Player.y = math.max(-half_h, math.min(half_h, Player.y))

    -- Trail
    Player.trail_timer = Player.trail_timer + dt
    if Player.trail_timer > 0.03 then
        Player.trail_timer = 0
        table.insert(Player.trail, {x = Player.x, y = Player.y, life = 0.4})
        if #Player.trail > 30 then table.remove(Player.trail, 1) end
    end

    -- Update trail
    for _, t in ipairs(Player.trail) do
        t.life = t.life - dt
    end
    for i = #Player.trail, 1, -1 do
        if Player.trail[i].life <= 0 then table.remove(Player.trail, i) end
    end

    -- Iframes
    if Player.iframes > 0 then
        Player.iframes = Player.iframes - dt
    end

    -- Passive regen
    if Player.hp < Player.max_hp then
        Player.regen_timer = Player.regen_timer + dt
        if Player.regen_timer >= 5 then
            Player.regen_timer = 0
            Player.heal(CONFIG.player.regen + Player.level * 0.5)
        end
    else
        Player.regen_timer = 0
    end
end

function Player.draw()
    if not Player.active then return end

    local base_alpha = 1.0
    local flash_red = false
    if Player.iframes > 0 then
        -- Pulsing transparency during iframe (damage recovery)
        base_alpha = 0.5 + 0.3 * math.sin(love.timer.getTime() * 25)
        -- Red flash frame
        flash_red = math.floor(Player.iframes * 15) % 2 == 0
    end

    -- Trail
    for _, t in ipairs(Player.trail) do
        local alpha = t.life / 0.4 * 0.3 * base_alpha
        love.graphics.setColor(0.5, 0.2, 0.8, alpha)
        love.graphics.circle("fill", t.x, t.y, Player.size * 0.5)
    end

    -- Outer glow
    love.graphics.setColor(0.5, 0.2, 0.8, 0.15 * base_alpha)
    love.graphics.circle("fill", Player.x, Player.y, Player.size * 2.5)

    -- Body
    if flash_red then
        love.graphics.setColor(1, 0.2, 0.2, base_alpha)
    else
        love.graphics.setColor(0.65, 0.3, 0.95, base_alpha)
    end
    love.graphics.circle("fill", Player.x, Player.y, Player.size)

    -- Inner
    if flash_red then
        love.graphics.setColor(1, 0.6, 0.6, 0.6 * base_alpha)
    else
        love.graphics.setColor(0.8, 0.5, 1, 0.6 * base_alpha)
    end
    love.graphics.circle("fill", Player.x, Player.y, Player.size * 0.6)

    -- Eye glow
    local ex = Player.x + math.cos(Player.move_angle or 0) * Player.size * 0.4
    local ey = Player.y + math.sin(Player.move_angle or 0) * Player.size * 0.4
    if flash_red then
        love.graphics.setColor(1, 0.8, 0.8, 0.8 * base_alpha)
    else
        love.graphics.setColor(1, 1, 1, 0.8 * base_alpha)
    end
    love.graphics.circle("fill", ex - 3, ey, 2.5)
    love.graphics.circle("fill", ex + 3, ey, 2.5)

    -- Weapon slots indicator
    for i, w in ipairs(Player.weapon_slots) do
        local angle = (i / #Player.weapon_slots) * math.pi * 2 + love.timer.getTime() * 1.5
        local rx = math.cos(angle) * Player.size * 1.6
        local ry = math.sin(angle) * Player.size * 1.6
        local c = w.rarity_color or {1,1,1,1}
        love.graphics.setColor(c[1], c[2], c[3], (0.4 + 0.3 * math.sin(love.timer.getTime() * 3 + i)) * base_alpha)
        love.graphics.circle("fill", Player.x + rx, Player.y + ry, 3)
    end

    -- Shield visual if armored
    if Player.armor > 0 then
        love.graphics.setColor(0.3, 0.6, 1, (0.12 + 0.08 * math.sin(love.timer.getTime() * 2)) * base_alpha)
        love.graphics.circle("fill", Player.x, Player.y, Player.size * 2)
        love.graphics.setColor(0.3, 0.6, 1, 0.3 * base_alpha)
        love.graphics.circle("line", Player.x, Player.y, Player.size * 2)
    end

    -- Health bar above player
    local bar_w = 40
    local bar_h = 4
    local hp_frac = Player.hp / Player.max_hp
    local bx = Player.x - bar_w / 2
    local by = Player.y - Player.size - 12

    love.graphics.setColor(0.2, 0.2, 0.2, 0.8)
    love.graphics.rectangle("fill", bx, by, bar_w, bar_h)
    local hp_color = hp_frac > 0.5 and {0.2, 1, 0.3, 0.9}
        or (hp_frac > 0.25 and {1, 0.8, 0.1, 0.9})
        or {1, 0.2, 0.2, 0.9}
    love.graphics.setColor(hp_color)
    love.graphics.rectangle("fill", bx + 1, by + 1, (bar_w - 2) * hp_frac, bar_h - 2)
end

return Player
