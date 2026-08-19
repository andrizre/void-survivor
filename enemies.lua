--============================================================================
-- Enemy system
--============================================================================

Enemies = {}

function Enemies.spawn(enemy_type, x, y, wave)
    local e = {
        x = x or (math.random() * 2 - 1) * Game.world_w * 0.6,
        y = y or (math.random() * 2 - 1) * Game.world_h * 0.6,
        active = true,
        invulnerable = false,
        slow_timer = 0,
        stunned = false,
        stun_timer = 0,
        hit_flash = 0,
    }

    local type_data = {
        drone = {
            name = "Drone", size = 10, hp = 15, speed = 160, damage = 8,
            color = {0.8, 0.3, 0.3}, score = 5, xp_drop = "small",
            behavior = "chase",
        },
        phantom = {
            name = "Phantom", size = 14, hp = 25, speed = 120, damage = 12,
            color = {0.6, 0.2, 0.8}, score = 8, xp_drop = "small",
            behavior = "flee_chase", phase_ability = true,
        },
        spitter = {
            name = "Spitter", size = 12, hp = 20, speed = 90, damage = 10,
            color = {0.3, 0.8, 0.3}, score = 10, xp_drop = "medium",
            behavior = "ranged",
            ranged_cooldown = 2.0, ranged_timer = 0,
            projectile_damage = 8, projectile_speed = 350,
        },
        brute = {
            name = "Brute", size = 20, hp = 80, speed = 70, damage = 20,
            color = {0.7, 0.4, 0.1}, score = 15, xp_drop = "medium",
            behavior = "chase",
            charge_cooldown = 3.0, charge_timer = 0, charging = false,
            charge_speed = 400,
        },
        stalker = {
            name = "Stalker", size = 11, hp = 18, speed = 200, damage = 10,
            color = {0.4, 0.4, 0.9}, score = 7, xp_drop = "small",
            behavior = "flank",
            flank_angle = math.random() * math.pi * 2,
        },
        shielder = {
            name = "Shielder", size = 18, hp = 40, speed = 80, damage = 5,
            color = {0.3, 0.5, 0.9}, score = 12, xp_drop = "medium",
            behavior = "protect",
        },
    }

    local td = type_data[enemy_type]
    if not td then td = type_data["drone"] end

    for k, v in pairs(td) do e[k] = v end
    e.max_hp = e.hp
    e.drop_type = enemy_type
    e.armor = 0

    -- Scale with wave
    local wave_scale = 1 + (wave or 0) * 0.12
    e.hp = math.floor(e.hp * wave_scale)
    e.max_hp = e.hp
    e.damage = e.damage * wave_scale
    e.size = e.size * (1 + (wave or 0) * 0.02)

    -- Elite check (~10% chance if wave > 1)
    e.is_elite = false
    if (wave or 0) > 1 and math.random() < 0.10 then
        e.is_elite = true
        e.hp = math.floor(e.hp * 2.5)
        e.max_hp = e.hp
        e.damage = e.damage * 1.5
        e.size = e.size * 1.8
        e.name = "Elite " .. e.name
        if e.xp_drop == "small" then
            e.xp_drop = "medium"
        elseif e.xp_drop == "medium" then
            e.xp_drop = "large"
        end
    end

    table.insert(Enemies, e)
    return e
end

function Enemies.update(dt)
    local px, py = Player.x, Player.y

    for i = #Enemies, 1, -1 do
        local e = Enemies[i]
        if not e.active then
            table.remove(Enemies, i)
        else
            -- Slow decay
            if e.slow_timer > 0 then
                e.slow_timer = e.slow_timer - dt
            else
                e.slow_timer = 0
            end

            -- Stun decay
            if e.stunned then
                e.stun_timer = e.stun_timer - dt
                if e.stun_timer <= 0 then e.stunned = false end
            end

            -- Hit flash
            if e.hit_flash > 0 then e.hit_flash = e.hit_flash - dt end

            -- Behavior
            local spd_mult = (e.slow_timer > 0) and 0.5 or 1.0
            if e.stunned then spd_mult = 0 end

            local dx = px - e.x
            local dy = py - e.y
            local dist = math.sqrt(dx * dx + dy * dy)

            if e.behavior == "chase" then
                if dist > 0 then
                    e.x = e.x + (dx / dist) * e.speed * spd_mult * dt
                    e.y = e.y + (dy / dist) * e.speed * spd_mult * dt
                end
            elseif e.behavior == "flee_chase" then
                e.phase_timer = (e.phase_timer or 0) + dt
                if e.phase_timer > 2 then
                    e.phase_timer = 0
                    e.phase_ability = not e.phase_ability
                end
                if e.phase_ability and dist < 200 then
                    -- Flee
                    if dist > 0 then
                        e.x = e.x - (dx / dist) * e.speed * spd_mult * dt
                        e.y = e.y - (dy / dist) * e.speed * spd_mult * dt
                    end
                else
                    -- Chase
                    if dist > 0 then
                        e.x = e.x + (dx / dist) * e.speed * spd_mult * dt
                        e.y = e.y + (dy / dist) * e.speed * spd_mult * dt
                    end
                end
            elseif e.behavior == "ranged" then
                -- Keep distance and shoot
                if dist < 200 then
                    if dist > 0 then
                        e.x = e.x - (dx / dist) * e.speed * spd_mult * dt
                        e.y = e.y - (dy / dist) * e.speed * spd_mult * dt
                    end
                elseif dist > 400 then
                    if dist > 0 then
                        e.x = e.x + (dx / dist) * e.speed * spd_mult * dt
                        e.y = e.y + (dy / dist) * e.speed * spd_mult * dt
                    end
                end
                -- Ranged attack
                e.ranged_timer = e.ranged_timer - dt
                if e.ranged_timer <= 0 and dist < 500 and Player.active then
                    e.ranged_timer = e.ranged_cooldown
                    local angle = math.atan2(py - e.y, px - e.x)
                    Projectiles.add({
                        x = e.x, y = e.y,
                        vx = math.cos(angle) * e.projectile_speed,
                        vy = math.sin(angle) * e.projectile_speed,
                        damage = e.projectile_damage,
                        size = 4,
                        life = 2.0,
                        max_life = 2.0,
                        dmg_type = "physical",
                        dmg_color = {0.3, 0.8, 0.3, 1},
                        shape = "circle",
                        hits_enemies = false,
                        hits_player = true,
                    })
                end
            elseif e.behavior == "flank" then
                -- Circle around player
                e.flank_angle = e.flank_angle + dt * 1.5
                local target_x = px + math.cos(e.flank_angle) * 180
                local target_y = py + math.sin(e.flank_angle) * 180
                local tdx = target_x - e.x
                local tdy = target_y - e.y
                local td = math.sqrt(tdx*tdx + tdy*tdy)
                if td > 0 then
                    e.x = e.x + (tdx / td) * e.speed * spd_mult * dt
                    e.y = e.y + (tdy / td) * e.speed * spd_mult * dt
                end
            elseif e.behavior == "protect" then
                -- Shield nearby allies
                if dist < 200 then
                    if dist > 0 then
                        e.x = e.x + (dx / dist) * e.speed * spd_mult * dt
                        e.y = e.y + (dy / dist) * e.speed * spd_mult * dt
                    end
                else
                    if dist > 0 then
                        e.x = e.x + (dx / dist) * e.speed * spd_mult * dt * 0.4
                        e.y = e.y + (dy / dist) * e.speed * spd_mult * dt * 0.4
                    end
                end
                -- Shield nearby enemies (reduce damage they take)
                for _, other in ipairs(Enemies) do
                    if other ~= e and other.active then
                        local od = math.sqrt((other.x - e.x)^2 + (other.y - e.y)^2)
                        if od < 80 then
                            other.armor = (other.armor or 0) + 1
                        end
                    end
                end
            end

            -- Keep in bounds
            local margin = 50
            e.x = math.max(-Game.world_w/2 + margin, math.min(Game.world_w/2 - margin, e.x))
            e.y = math.max(-Game.world_h/2 + margin, math.min(Game.world_h/2 - margin, e.y))

            -- Contact damage
            if Player.active and Player.iframes <= 0 then
                local pd = math.sqrt((Player.x - e.x)^2 + (Player.y - e.y)^2)
                if pd < Player.size + e.size then
                    -- Thorns
                    local thorn_dmg = Player.thorns * 0.5 + 1
                    if thorn_dmg > 1 then
                        e:take_damage(thorn_dmg, "physical")
                    end
                    Player.take_damage(e.damage, "physical")
                end
            end
        end
    end
end

function Enemies.draw()
    local t = love.timer.getTime()
    for _, e in ipairs(Enemies) do
        if not e.active then goto continue end

        local flash = e.hit_flash > 0 and math.floor(e.hit_flash * 20) % 2 == 0

        if not flash then
            -- Elite Aura glow
            if e.is_elite then
                local aura_pulse = 0.4 + 0.2 * math.sin(t * 8)
                love.graphics.setColor(1, 0.8, 0.2, aura_pulse * 0.4)
                love.graphics.circle("fill", e.x, e.y, e.size * 1.5)
                love.graphics.setColor(1, 0.8, 0.2, aura_pulse * 0.8)
                love.graphics.setLineWidth(2)
                love.graphics.circle("line", e.x, e.y, e.size * 1.5)
                love.graphics.setLineWidth(1)
            end

            -- Body
            local c = e.color
            local slowed = e.slow_timer > 0
            local stunned = e.stunned
            local shielded = e.armor and e.armor > 0

            if stunned then
                love.graphics.setColor(1, 1, 0.5, 0.8)
            elseif slowed then
                love.graphics.setColor(0.4, 0.6, 1, 0.9)
            elseif e.is_elite then
                -- Gold tint to base color
                love.graphics.setColor(c[1] * 0.7 + 0.3, c[2] * 0.7 + 0.2, c[3] * 0.7, 0.95)
            else
                love.graphics.setColor(c[1], c[2], c[3], 0.9)
            end

            if e.behavior == "brute" then
                love.graphics.rectangle("fill", e.x - e.size, e.y - e.size * 0.7,
                    e.size * 2, e.size * 1.4)
            elseif e.behavior == "ranged" then
                love.graphics.polygon("fill",
                    e.x, e.y - e.size,
                    e.x - e.size * 0.8, e.y + e.size * 0.6,
                    e.x + e.size * 0.8, e.y + e.size * 0.6)
            elseif e.behavior == "protect" then
                love.graphics.rectangle("fill", e.x - e.size * 0.7, e.y - e.size * 0.7,
                    e.size * 1.4, e.size * 1.4)
                if shielded then
                    love.graphics.setColor(0.3, 0.5, 0.9, 0.2)
                    love.graphics.circle("fill", e.x, e.y, e.size * 1.5)
                end
            elseif e.behavior == "flank" then
                -- Diamond shape
                love.graphics.polygon("fill",
                    e.x, e.y - e.size,
                    e.x + e.size * 0.7, e.y,
                    e.x, e.y + e.size,
                    e.x - e.size * 0.7, e.y)
            else
                love.graphics.circle("fill", e.x, e.y, e.size)
            end

            -- Eye
            local edx = Player.x - e.x
            local edy = Player.y - e.y
            local edist = math.sqrt(edx*edx + edy*edy)
            if edist > 0 then
                local ex = e.x + (edx / edist) * e.size * 0.4
                local ey = e.y + (edy / edist) * e.size * 0.4
                love.graphics.setColor(1, 0.1, 0.1, 0.9)
                love.graphics.circle("fill", ex, ey, 2.5)
            end

            -- Elite Name tag
            if e.is_elite then
                love.graphics.setFont(ui.fonts.tiny)
                love.graphics.setColor(1, 0.8, 0.2, 0.8)
                love.graphics.printf(e.name, e.x - 60, e.y - e.size - 18, 120, "center")
            end

            -- HP bar for damaged enemies
            if e.hp < e.max_hp then
                local bar_w = e.size * 2
                local bar_h = 3
                local frac = e.hp / e.max_hp
                love.graphics.setColor(0.2, 0.2, 0.2, 0.7)
                love.graphics.rectangle("fill", e.x - bar_w/2, e.y - e.size - 6, bar_w, bar_h)
                love.graphics.setColor(frac > 0.5 and {0.2, 1, 0.3} or (frac > 0.25 and {1, 0.8, 0.1} or {1, 0.2, 0.2}))
                love.graphics.rectangle("fill", e.x - bar_w/2 + 1, e.y - e.size - 5, (bar_w - 2) * frac, bar_h - 1)
            end
        end

        ::continue::
    end
end

-- Take damage helper on enemies
function Enemies.take_damage(e, amount, dmg_type)
    if not e.active or e.invulnerable then return false end

    -- Armor reduction
    if e.armor and e.armor > 0 then
        amount = amount * (1 - e.armor * 0.05)
    end

    -- Shielders protect nearby
    for _, other in ipairs(Enemies) do
        if other ~= e and other.active and other.behavior == "protect" then
            local d = math.sqrt((other.x - e.x)^2 + (other.y - e.y)^2)
            if d < 80 then
                amount = amount * 0.5
                Particles.emit_spark(e.x, e.y, {0.3, 0.5, 0.9}, 3, 60)
                break
            end
        end
    end

    amount = math.max(1, amount)
    e.hp = e.hp - amount
    e.hit_flash = 0.1

    -- Play hit sound
    if audio and audio.hit then audio.hit() end

    -- Damage number
    local dnc = CONFIG.dmg_type_colors[dmg_type] or {1,1,1,1}
    Game.add_damage_number(e.x, e.y - e.size - 5, math.floor(amount), dnc)

    if e.hp <= 0 then
        e.active = false
        e.hp = 0
        Player.kills = Player.kills + 1

        -- Play kill sound
        if audio and audio.kill then audio.kill() end

        -- Shard reward (meta currency)
        local base_shards = 1 + math.floor(Game.wave * 0.2)
        if e.is_elite then
            base_shards = base_shards * 3 + 2
        end
        Player.void_shards = Player.void_shards + base_shards
        CONFIG.meta.shards = CONFIG.meta.shards + base_shards

        -- XP drop
        local xp_type = e.xp_drop or "small"
        local xp_cfg = CONFIG.combat.xp_orbs[xp_type]
        Collectibles.spawn_xp(e.x, e.y, xp_cfg.value, xp_cfg.color, xp_cfg.speed)

        -- Rare chance of HP drop
        if math.random() < 0.08 then
            Collectibles.spawn_hp(e.x, e.y)
        end

        -- Screen shake on kill
        if e.size > 15 then Camera.shake(3) end

        Particles.emit_death(e.x, e.y, e.color)
        return amount
    end
    return amount
end

-- Override for enemy take_damage
do
    local mt = {}
    function mt.__index(e, key)
        if key == "take_damage" then
            return function(e, amount, dmg_type)
                return Enemies.take_damage(e, amount, dmg_type)
            end
        end
        return rawget(e, key)
    end
    -- This is a class approach; will be handled via direct function call
end

-- Convenience: enemy:take_damage will be called as Enemies.take_damage(e, ...)
-- We inject the method into each enemy at spawn time
local orig_spawn = Enemies.spawn
Enemies.spawn = function(enemy_type, x, y, wave)
    local e = orig_spawn(enemy_type, x, y, wave)
    e.take_damage = function(self, amount, dmg_type)
        return Enemies.take_damage(self, amount, dmg_type)
    end
    return e
end

return Enemies
