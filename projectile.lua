--============================================================================
-- Projectile system
--============================================================================

Projectiles = {}

function Projectiles.add(proj)
    proj.homing = proj.homing or 0
    proj.pierce = proj.pierce or 0
    proj.pierce_max = proj.pierce_max or 0
    table.insert(Projectiles, proj)
end

function Projectiles.update(dt)
    for i = #Projectiles, 1, -1 do
        local p = Projectiles[i]
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        p.life = p.life - dt
        p.timer = (p.timer or 0) + dt

        -- Homing
        if p.homing > 0 then
            local nearest = nil
            local ndist = p.homing * 60
            for _, e in ipairs(Enemies) do
                if e.active then
                    local d = math.sqrt((e.x - p.x)^2 + (e.y - p.y)^2)
                    if d < ndist then
                        ndist = d
                        nearest = e
                    end
                end
            end
            if nearest then
                local angle = math.atan2(nearest.y - p.y, nearest.x - p.x)
                local cur = math.atan2(p.vy, p.vx)
                local diff = angle - cur
                if diff > math.pi then diff = diff - math.pi * 2
                elseif diff < -math.pi then diff = diff + math.pi * 2 end
                local new = cur + diff * math.min(1, 5 * dt)
                local spd = math.sqrt(p.vx^2 + p.vy^2)
                p.vx = math.cos(new) * spd
                p.vy = math.sin(new) * spd
            end
        end

        -- Trail
        if p.trail_color then
            for _ = 1, 2 do
                Particles.emit_trail(p.x, p.y, p.trail_color, 1)
            end
        end

        -- Collision with enemies (player projectiles)
        if p.hits_enemies ~= false then
            -- Check vs regular enemies
            for _, e in ipairs(Enemies) do
                if e.active and not e.invulnerable then
                    local dx = p.x - e.x
                    local dy = p.y - e.y
                    local dist = math.sqrt(dx * dx + dy * dy)
                    local hit_dist = (p.size or 4) + (e.size or 12)
                    if dist < hit_dist then
                        -- Hit!
                        local dmg = p.damage * Player.damage_mult
                        local is_crit = math.random() < 0.10 -- 10% Crit chance
                        if is_crit then
                            dmg = dmg * 2
                        end

                        -- Synergies
                        if p.dmg_type == "void" and Weapons.active_synergies["void_affinity"] then
                            dmg = dmg * 1.20
                        elseif p.dmg_type == "fire" and Weapons.active_synergies["inferno"] then
                            dmg = dmg * 1.30
                        elseif p.dmg_type == "lightning" and Weapons.active_synergies["storm"] then
                            if e.slow_timer and e.slow_timer > 0 then
                                dmg = dmg * 1.30
                            end
                        end

                        local actual = e:take_damage(dmg, p.dmg_type)
                        if actual then
                            Particles.emit_spark(p.x, p.y, p.dmg_color or {1,1,0.2}, 6, 150)
                            if is_crit then
                                Particles.emit_text_popup(e.x, e.y - e.size - 15, "CRIT!", {1, 0.3, 0.3, 1})
                            end
                            if Player.lifesteal > 0 then
                                Player.heal(actual * Player.lifesteal * 0.1)
                            end

                            -- Arcane Overload Synergy
                            if Weapons.active_synergies["arcane_overload"] and e.hp <= 0 then
                                if math.random() < 0.15 then
                                    -- Spawn small lighting sparks that damage nearby enemies
                                    for j = 1, 3 do
                                        local angle = math.random() * math.pi * 2
                                        Projectiles.add({
                                            x = e.x, y = e.y,
                                            vx = math.cos(angle) * 400,
                                            vy = math.sin(angle) * 400,
                                            damage = p.damage * 0.5,
                                            size = 3,
                                            life = 0.5,
                                            max_life = 0.5,
                                            dmg_type = "lightning",
                                            dmg_color = {1, 1, 0.2, 1},
                                            shape = "circle",
                                            hits_enemies = true,
                                            hits_player = false,
                                        })
                                    end
                                end
                            end
                        end
                        p.pierce = (p.pierce or 0) + 1
                        if p.pierce > (p.pierce_max or 0) + Player.pierce_bonus then
                            p.life = -1
                        end
                        -- Chain lightning
                        if p.chain and p.chain_targets and p.chain_targets > 0 then
                            p.chain_targets = p.chain_targets - 1
                            -- Find next target
                            local next_e = nil
                            local nd = 200
                            for _, ce in ipairs(Enemies) do
                                if ce.active and ce ~= e then
                                    local cd = math.sqrt((ce.x - e.x)^2 + (ce.y - e.y)^2)
                                    if cd < nd then nd = cd; next_e = ce end
                                end
                            end
                            if next_e then
                                -- Chain visual (line + particles)
                                for _ = 1, 5 do
                                    local frac = math.random()
                                    local cx = e.x + (next_e.x - e.x) * frac
                                    local cy = e.y + (next_e.y - e.y) * frac
                                    Particles.emit_spark(cx, cy, {1,1,0.2}, 2, 100)
                                end
                                local actual = next_e:take_damage(p.damage * 0.6, p.dmg_type)
                                if actual and Player.lifesteal > 0 then
                                    Player.heal(actual * Player.lifesteal * 0.1)
                                end
                            end
                        end
                        -- Bounce
                        if p.bounce and p.life > 0 then
                            local nx = (e.x - p.x) / dist
                            local ny = (e.y - p.y) / dist
                            p.vx = p.vx - 2 * (p.vx * nx + p.vy * ny) * nx
                            p.vy = p.vy - 2 * (p.vx * nx + p.vy * ny) * ny
                        end
                        break
                    end
                end
            end
            -- Check vs boss
            if p.life > 0 and Boss and Boss.active and Boss.current and Boss.current.active then
                local b = Boss.current
                local dx = p.x - b.x
                local dy = p.y - b.y
                local dist = math.sqrt(dx * dx + dy * dy)
                local hit_dist = (p.size or 4) + (b.size or 30)
                if dist < hit_dist then
                    local dmg = p.damage * Player.damage_mult
                    local is_crit = math.random() < 0.10
                    if is_crit then
                        dmg = dmg * 2
                    end

                    -- Synergies
                    if p.dmg_type == "void" and Weapons.active_synergies["void_affinity"] then
                        dmg = dmg * 1.20
                    elseif p.dmg_type == "fire" and Weapons.active_synergies["inferno"] then
                        dmg = dmg * 1.30
                    elseif p.dmg_type == "lightning" and Weapons.active_synergies["storm"] then
                        if b.slow_timer and b.slow_timer > 0 then
                            dmg = dmg * 1.30
                        end
                    end

                    local actual = b:take_damage(dmg, p.dmg_type)
                    if actual then
                        Particles.emit_spark(p.x, p.y, p.dmg_color or {1,1,0.2}, 10, 200)
                        if is_crit then
                            Particles.emit_text_popup(b.x, b.y - b.size - 15, "CRIT!", {1, 0.3, 0.3, 1})
                        end
                        if Player.lifesteal > 0 then
                            Player.heal(actual * Player.lifesteal * 0.1)
                        end
                    end
                    p.pierce = (p.pierce or 0) + 1
                    if p.pierce > (p.pierce_max or 0) + Player.pierce_bonus then
                        p.life = -1
                    end
                end
            end
        end

        -- Collision with player (enemy projectiles)
        if p.hits_player == true and Player.active then
            local dx = p.x - Player.x
            local dy = p.y - Player.y
            local dist = math.sqrt(dx * dx + dy * dy)
            local hit_dist = (p.size or 4) + Player.size
            if dist < hit_dist then
                Player.take_damage(p.damage, p.dmg_type)
                p.life = -1
            end
        end

        -- Remove if dead
        if p.life <= 0 or p.x < -Game.world_w or p.x > Game.world_w
            or p.y < -Game.world_h or p.y > Game.world_h then
            table.remove(Projectiles, i)
        end
    end
end

function Projectiles.draw()
    for _, p in ipairs(Projectiles) do
        local alpha = math.max(0.2, p.life / (p.max_life or 1))
        local c = p.dmg_color or {1,1,0.5,1}

        if p.shape == "laser" then
            -- Laser beam
            love.graphics.setColor(c[1], c[2], c[3], alpha * 0.6)
            love.graphics.setLineWidth((p.size or 3) * Player.area_mult)
            local ang = math.atan2(p.vy, p.vx)
            local len = 20 * Player.area_mult
            love.graphics.line(p.x, p.y, p.x - math.cos(ang) * len, p.y - math.sin(ang) * len)
            love.graphics.setLineWidth(1)
            -- Tip glow
            love.graphics.setColor(c[1], c[2], c[3], alpha * 0.3)
            love.graphics.circle("fill", p.x, p.y, (p.size or 3) * Player.area_mult * 3)
        elseif p.shape == "arc" then
            -- Arc / crescent
            love.graphics.setColor(c[1], c[2], c[3], alpha)
            love.graphics.circle("fill", p.x, p.y, (p.size or 5) * Player.area_mult)
            love.graphics.setColor(1, 1, 1, alpha * 0.4)
            love.graphics.circle("fill", p.x, p.y, (p.size or 5) * Player.area_mult * 0.5)
        elseif p.shape == "orb" then
            -- Orbiting projectile
            love.graphics.setColor(c[1], c[2], c[3], alpha)
            love.graphics.circle("fill", p.x, p.y, (p.size or 6) * Player.area_mult)
            love.graphics.setColor(1, 1, 1, alpha * 0.3)
            love.graphics.circle("fill", p.x, p.y, (p.size or 6) * Player.area_mult * 0.3)
        else
            -- Default circle
            love.graphics.setColor(c[1], c[2], c[3], alpha)
            love.graphics.circle("fill", p.x, p.y, (p.size or 4) * Player.area_mult)
        end
    end
end

return Projectiles
