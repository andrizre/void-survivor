--============================================================================
-- Weapon definitions & auto-attack system
--============================================================================

Weapons = {}
Weapons.registry = {}

--============================================================================
-- Weapon definition helper
--============================================================================
function Weapons.define(w)
    w.id = w.id or #Weapons.registry + 1
    w.rarity = w.rarity or "common"
    w.rarity_color = CONFIG.rarity[w.rarity]
    w.dmg_type = w.dmg_type or "physical"
    w.dmg_color = CONFIG.dmg_type_colors[w.dmg_type]
    w.shape = w.shape or "circle"
    w.base_damage = w.base_damage or 10
    w.base_cooldown = w.base_cooldown or 0.5
    w.base_projectiles = w.base_projectiles or 1
    w.base_size = w.base_size or 4
    w.base_speed = w.base_speed or 600
    w.base_pierce = w.base_pierce or 0
    w.base_range = w.base_range or 600
    w.homing = w.homing or 0
    w.bounce = w.bounce or false
    w.trail_color = w.trail_color or nil
    w.description = w.description or ""
    w.name = w.name or "Unknown Weapon"
    w.on_fire = w.on_fire or function(wp, px, py, aim_x, aim_y)
        -- Default fire: shoot projectiles toward aim direction
        for i = 1, wp.projectiles do
            local angle = math.atan2(aim_y - py, aim_x - px)
            if wp.projectiles > 1 then
                local spread = (i - (wp.projectiles + 1) / 2) * 0.12
                angle = angle + spread
            end
            local spd = wp.speed * Player.projectile_speed_mult
            Projectiles.add({
                x = px, y = py,
                vx = math.cos(angle) * spd,
                vy = math.sin(angle) * spd,
                damage = wp.damage,
                size = wp.size * Player.area_mult,
                life = wp.range / spd,
                max_life = wp.range / spd,
                dmg_type = wp.dmg_type,
                dmg_color = wp.dmg_color,
                shape = wp.shape,
                trail_color = wp.trail_color,
                pierce = 0,
                pierce_max = wp.pierce + Player.pierce_bonus,
                homing = wp.homing,
                bounce = wp.bounce,
                hits_enemies = true,
            })
        end
    end
    w.on_level = w.on_level or function(wp) end
    Weapons.registry[w.id] = w
end

--============================================================================
-- Define weapons
--============================================================================

-- 1. Void Bolt — default, piercing shot
Weapons.define({
    name = "Void Bolt",
    rarity = "common",
    dmg_type = "void",
    description = "Piercing void projectile",
    base_damage = 12,
    base_cooldown = 0.4,
    base_speed = 700,
    base_size = 4,
    base_pierce = 0,
    shape = "circle",
    trail_color = {0.6, 0.2, 0.9},
})

-- 2. Flame Burst — short range, cone AoE
Weapons.define({
    name = "Flame Burst",
    rarity = "uncommon",
    dmg_type = "fire",
    description = "Short-range flame cone",
    base_damage = 18,
    base_cooldown = 0.7,
    base_projectiles = 5,
    base_speed = 450,
    base_size = 5,
    base_range = 350,
    shape = "laser",
    trail_color = {1, 0.4, 0.1},
    on_fire = function(wp, px, py, aim_x, aim_y)
        local base_angle = math.atan2(aim_y - py, aim_x - px)
        for i = 1, wp.projectiles do
            local angle = base_angle + (i - (wp.projectiles + 1) / 2) * 0.1
            local spd = wp.speed * Player.projectile_speed_mult
            Projectiles.add({
                x = px, y = py,
                vx = math.cos(angle) * spd,
                vy = math.sin(angle) * spd,
                damage = wp.damage,
                size = wp.size * Player.area_mult,
                life = wp.range / spd,
                max_life = wp.range / spd,
                dmg_type = wp.dmg_type,
                dmg_color = wp.dmg_color,
                shape = "laser",
                trail_color = wp.trail_color,
                pierce = 99,  -- pierces all
                pierce_max = 99,
                homing = 0,
                hits_enemies = true,
            })
        end
    end,
})

-- 3. Frost Shard — slow enemies
Weapons.define({
    name = "Frost Shard",
    rarity = "uncommon",
    dmg_type = "ice",
    description = "Slows enemies on hit",
    base_damage = 15,
    base_cooldown = 0.6,
    base_speed = 650,
    base_size = 6,
    base_pierce = 1,
    shape = "arc",
    trail_color = {0.3, 0.7, 1},
})

-- 4. Lightning Orb — auto-aim, chain lightning
Weapons.define({
    name = "Lightning Orb",
    rarity = "rare",
    dmg_type = "lightning",
    description = "Homing orb with chain lightning",
    base_damage = 20,
    base_cooldown = 1.0,
    base_projectiles = 1,
    base_speed = 400,
    base_size = 8,
    homing = 5,
    shape = "orb",
    trail_color = {1, 1, 0.2},
    on_fire = function(wp, px, py, aim_x, aim_y)
        -- Find nearest enemy
        local target = nil
        local nd = 9999
        for _, e in ipairs(Enemies) do
            if e.active then
                local d = math.sqrt((e.x - px)^2 + (e.y - py)^2)
                if d < nd then nd = d; target = e end
            end
        end
        if not target then return end
        local spd = wp.speed * Player.projectile_speed_mult
        local angle = math.atan2(target.y - py, target.x - px)
        Projectiles.add({
            x = px, y = py,
            vx = math.cos(angle) * spd,
            vy = math.sin(angle) * spd,
            damage = wp.damage,
            size = wp.size * Player.area_mult,
            life = 3.0,
            max_life = 3.0,
            dmg_type = wp.dmg_type,
            dmg_color = wp.dmg_color,
            shape = "orb",
            trail_color = wp.trail_color,
            pierce = 0,
            pierce_max = 0,
            homing = wp.homing,
            hits_enemies = true,
            chain = true,
            chain_targets = 3,
        })
    end,
})

-- 5. Void Blades — orbiting blades
Weapons.define({
    name = "Void Blades",
    rarity = "rare",
    dmg_type = "void",
    description = "Orbiting blades that spin around you",
    base_damage = 14,
    base_cooldown = 0.01,  -- continuous
    base_size = 5,
    shape = "arc",
    trail_color = {0.7, 0.3, 1},
    on_fire = function(wp, px, py, aim_x, aim_y)
        -- Already handled via update_orbital() — this weapon spawns persistent orbs
        -- This is a stub; actual logic in Weapons.update_weapons
    end,
})
-- Orbital blade data stored separately
OrbitalBlades = {}

-- 6. Arcane Staff — charged shot
Weapons.define({
    name = "Arcane Staff",
    rarity = "epic",
    dmg_type = "void",
    description = "Charges up, fires a massive piercing beam",
    base_damage = 45,
    base_cooldown = 2.0,
    base_speed = 1000,
    base_size = 10,
    base_projectiles = 1,
    base_pierce = 10,
    shape = "laser",
    trail_color = {0.8, 0.4, 1},
    charge_time = 0.6,
    on_fire = function(wp, px, py, aim_x, aim_y)
        local angle = math.atan2(aim_y - py, aim_x - px)
        local spd = wp.speed * Player.projectile_speed_mult
        Projectiles.add({
            x = px, y = py,
            vx = math.cos(angle) * spd,
            vy = math.sin(angle) * spd,
            damage = wp.damage * 2.5,
            size = wp.size * Player.area_mult * 2,
            life = 1.5,
            max_life = 1.5,
            dmg_type = wp.dmg_type,
            dmg_color = wp.dmg_color,
            shape = "laser",
            trail_color = wp.trail_color,
            pierce = 99,
            pierce_max = 99,
            hits_enemies = true,
        })
    end,
})

-- 7. Inferno Ring — fire aura
Weapons.define({
    name = "Inferno Ring",
    rarity = "epic",
    dmg_type = "fire",
    description = "Burning aura around player",
    base_damage = 8,
    base_cooldown = 0.3,
    base_size = 6,
    shape = "circle",
    trail_color = {1, 0.5, 0},
    on_fire = function(wp, px, py, aim_x, aim_y)
            -- Aura tick: damage all nearby enemies
            local range = (80 + wp.level * 15) * Player.area_mult
            local dmg = wp.damage
            if Weapons.active_synergies["inferno"] then
                range = range * 1.25
                dmg = dmg * 1.30
            end
            for _, e in ipairs(Enemies) do
                if e.active then
                    local d = math.sqrt((e.x - px)^2 + (e.y - py)^2)
                    if d < range then
                        local actual = e:take_damage(dmg, "fire")
                    if actual then
                        -- Visual
                        Particles.emit_spark(e.x, e.y, {1, 0.4, 0.1}, 3, 80)
                    end
                end
            end
        end
    end,
})

-- 8. Heaven's Judgment — screen-wide columns
Weapons.define({
    name = "Heaven's Judgment",
    rarity = "legendary",
    dmg_type = "lightning",
    description = "Calls lightning columns from above",
    base_damage = 60,
    base_cooldown = 3.5,
    base_projectiles = 5,
    base_size = 8,
    shape = "laser",
    trail_color = {1, 1, 0.3},
    on_fire = function(wp, px, py, aim_x, aim_y)
        for i = 1, wp.projectiles do
            local tx = math.random() * Game.world_w - Game.world_w/2
            local ty = math.random() * Game.world_h - Game.world_h/2
            -- Visual lightning column
            Particles.emit_heavy(tx, ty, {1, 1, 0.3}, 15, 200)
            Camera.shake(3)
            -- Damage enemies in area
            local range = 60 * Player.area_mult
            for _, e in ipairs(Enemies) do
                if e.active then
                    local d = math.sqrt((e.x - tx)^2 + (e.y - ty)^2)
                    if d < range then
                        e:take_damage(wp.damage, "lightning")
                    end
                end
            end
        end
    end,
})

--============================================================================
-- Weapon runtime instances (for the player's inventory)
--============================================================================

function Weapons.create_instance(weapon_id)
    local def = Weapons.registry[weapon_id]
    if not def then return nil end
    return {
        id = weapon_id,
        name = def.name,
        rarity = def.rarity,
        rarity_color = def.rarity_color,
        dmg_type = def.dmg_type,
        dmg_color = def.dmg_color,
        shape = def.shape,
        trail_color = def.trail_color,
        description = def.description,
        level = 1,
        damage = def.base_damage,
        cooldown = def.base_cooldown,
        projectiles = def.base_projectiles,
        size = def.base_size,
        speed = def.base_speed,
        pierce = def.base_pierce,
        range = def.base_range,
        homing = def.homing,
        bounce = def.bounce,
        on_fire = def.on_fire,
        on_level = def.on_level,
        timer = 0,
        charge_time = def.charge_time or 0,
        charging = false,
        charge_timer = 0,
    }
end

function Weapons.level_up_weapon(wp)
    wp.level = wp.level + 1
    wp.damage = wp.damage * 1.25
    if wp.projectiles < 10 and math.random() < 0.3 then
        wp.projectiles = wp.projectiles + 1
    end
    if wp.pierce < 5 and math.random() < 0.2 then
        wp.pierce = wp.pierce + 1
    end
    wp.cooldown = math.max(0.1, wp.cooldown * 0.95)
    if wp.on_level then wp.on_level(wp) end
end

--============================================================================
-- Weapon update loop (auto-fire + orbital weapons)
--============================================================================

function Weapons.update_weapons(dt)
    if not Player.active then return end

    local mx, my = love.mouse.getPosition()
    local wx, wy = Camera.screen_to_world(mx, my)

    for _, wp in ipairs(Player.weapon_slots) do
        -- Charge weapons
        if wp.charge_time and wp.charge_time > 0 then
            if love.mouse.isDown(1) then
                wp.charging = true
                wp.charge_timer = math.min(wp.charge_timer + dt, wp.charge_time)
            elseif wp.charging then
                -- Fire charged shot
                local charge_frac = wp.charge_timer / wp.charge_time
                wp.damage = wp.damage * (1 + charge_frac * 2)
                wp.on_fire(wp, Player.x, Player.y, wx, wy)
                if audio and audio.shoot then audio.shoot() end
                wp.damage = wp.damage / (1 + charge_frac * 2)
                wp.charging = false
                wp.charge_timer = 0
                wp.timer = wp.cooldown * Player.attack_speed_mult
            end
        end

        -- Normal cooldown auto-fire
        if not wp.charging then
            wp.timer = wp.timer - dt
            if wp.timer <= 0 and wp.on_fire then
                if wp.id ~= 5 then  -- Non-orbital weapons
                    wp.on_fire(wp, Player.x, Player.y, wx, wy)
                    if audio and audio.shoot then audio.shoot() end
                    wp.timer = wp.cooldown * Player.attack_speed_mult
                end
            end
        end
    end

    -- Orbital blades (weapon id 5)
    for _, wp in ipairs(Player.weapon_slots) do
        if wp.id == 5 then
            local desired = 1 + math.floor(wp.level / 2)
            while #OrbitalBlades < desired do
                table.insert(OrbitalBlades, { angle = math.random() * math.pi * 2 })
            end
            while #OrbitalBlades > desired do
                table.remove(OrbitalBlades)
            end
            for i, ob in ipairs(OrbitalBlades) do
                ob.angle = ob.angle + dt * (2.0 + wp.level * 0.3)
                local rad = 50 + wp.level * 5
                local bx = Player.x + math.cos(ob.angle) * rad
                local by = Player.y + math.sin(ob.angle) * rad
                -- Damage enemies
                local dmg = wp.damage
                if Weapons.active_synergies["void_affinity"] then
                    dmg = dmg * 1.20
                end
                for _, e in ipairs(Enemies) do
                    if e.active then
                        local d = math.sqrt((e.x - bx)^2 + (e.y - by)^2)
                        if d < wp.size * Player.area_mult + e.size then
                            e:take_damage(dmg * dt * 3, "void")
                            Particles.emit_spark(bx, by, {0.7, 0.3, 1}, 3, 100)
                        end
                    end
                end
                -- Draw handled here
                ob.draw_x = bx
                ob.draw_y = by
            end
        end
    end

    -- Inferno Ring (id 7) auto-aura is already handled in on_fire via timer
end

--============================================================================
-- Synergy system
--============================================================================
Weapons.active_synergies = {}

function Weapons.check_synergies()
    -- Clear current synergies
    for k, v in pairs(Weapons.active_synergies) do
        Weapons.active_synergies[k] = nil
    end

    -- Map owned weapon IDs
    local owned = {}
    for _, wp in ipairs(Player.weapon_slots) do
        owned[wp.id] = true
    end

    -- 1. Void Affinity: Void Bolt (1) + Void Blades (5)
    if owned[1] and owned[5] then
        Weapons.active_synergies["void_affinity"] = {
            name = "Void Affinity",
            desc = "+20% Void Damage"
        }
    end

    -- 2. Inferno: Flame Burst (2) + Inferno Ring (7)
    if owned[2] and owned[7] then
        Weapons.active_synergies["inferno"] = {
            name = "Inferno",
            desc = "+30% Fire Damage, +25% Fire AoE"
        }
    end

    -- 3. Storm: Frost Shard (3) + Lightning Orb (4)
    if owned[3] and owned[4] then
        Weapons.active_synergies["storm"] = {
            name = "Storm",
            desc = "Slowed targets take +30% Lightning Dmg"
        }
    end

    -- 4. Arcane Overload: Arcane Staff (6) + Heaven's Judgment (8)
    if owned[6] and owned[8] then
        Weapons.active_synergies["arcane_overload"] = {
            name = "Arcane Overload",
            desc = "15% chance on kill to spark lightning"
        }
    end
end

function Weapons.draw_orbital()
    for _, ob in ipairs(OrbitalBlades) do
        if ob.draw_x then
            love.graphics.setColor(0.7, 0.3, 1, 0.8)
            love.graphics.circle("fill", ob.draw_x, ob.draw_y, 4 * Player.area_mult)
            love.graphics.setColor(1, 1, 1, 0.4)
            love.graphics.circle("fill", ob.draw_x, ob.draw_y, 2 * Player.area_mult)
        end
    end
end

return Weapons
