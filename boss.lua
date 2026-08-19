--============================================================================
-- Boss system
--============================================================================

Boss = {
    active = false,
    current = nil,
    defeated = 0,
}

function Boss.spawn(wave)
    local boss_num = math.floor(wave / CONFIG.waves.boss_every)
    local tier = math.min(3, 1 + math.floor(boss_num / 3))

    -- Spawn positions around map edges
    local margin = 100
    local side = math.random(4)
    local bx, by
    if side == 1 then bx = -Game.world_w/2 + margin + math.random() * 200; by = -Game.world_h/2 + margin + math.random() * 200
    elseif side == 2 then bx = Game.world_w/2 - margin - math.random() * 200; by = -Game.world_h/2 + margin + math.random() * 200
    elseif side == 3 then bx = math.random() * 2 - 1 * (Game.world_w/2 - margin); by = -Game.world_h/2 + margin + math.random() * 200
    else bx = math.random() * 2 - 1 * (Game.world_w/2 - margin); by = Game.world_h/2 - margin - math.random() * 200
    end

    local boss = {
        x = bx, y = by,
        active = true,
        invulnerable = false,
        hit_flash = 0,
        slow_timer = 0,
        stunned = false,
        stun_timer = 0,
        armor = tier,
        defeated = false,
        spawn_wave = wave,
        tier = tier,
        boss_num = boss_num,

        -- Stats scale with tier & wave
        name = tier == 1 and "Void Warden" or (tier == 2 and "Abyss Lord" or "Oblivion Titan"),
        size = 30 + tier * 10,
        hp = math.floor((200 + wave * 40) * (1 + tier * 0.8)),
        speed = 60 + tier * 20,
        damage = math.floor((15 + wave * 3) * (1 + tier * 0.5)),
        color = tier == 1 and {0.7, 0.2, 0.9} or (tier == 2 and {0.9, 0.2, 0.4} or {0.95, 0.3, 0.1}),

        -- Phases
        phase = 1,
        max_phases = 3,
        phase_hp_threshold = 0.7,  -- phase 2 at 70% HP, phase 3 at 40%

        -- Attack patterns
        attack_timer = 0,
        attack_cooldown = 1.5 + math.random(),
        pattern = "charge",
        attack_phase = 1,
        enrage_timer = 0,
        enraged = false,

        -- Summon
        summon_timer = 0,
        summon_interval = 6,

        -- Visual
        aura_phase = 0,
    }

    boss.max_hp = boss.hp
    boss.take_damage = function(self, amount, dmg_type)
        return Boss.take_damage(self, amount, dmg_type)
    end

    Boss.current = boss
    Boss.active = true

    -- Boss entrance effect
    Particles.emit_death(bx, by, {0.5, 0.1, 0.8})
    Camera.shake(10)

    -- Play warning sound
    if audio and audio.boss_warning then
        audio.boss_warning()
    end

    -- Show warning
    Game.setMessage("BOSS: " .. boss.name, 3.0)
end

function Boss.take_damage(self, amount, dmg_type)
    if not self.active or self.invulnerable then return 0 end

    amount = amount * (1 - self.armor * 0.04)
    amount = math.max(1, amount)
    self.hp = self.hp - amount
    self.hit_flash = 0.08

    local dnc = CONFIG.dmg_type_colors[dmg_type] or {1,1,1,1}
    -- Bigger damage numbers for boss
    table.insert(Game.damage_numbers, {
        x = self.x + (math.random() - 0.5) * self.size,
        y = self.y - self.size * 0.5,
        text = tostring(math.floor(amount)),
        color = dnc,
        life = CONFIG.dmg_number.duration,
    })

    Particles.emit_spark(self.x, self.y, dnc, 8, 200)

    -- Phase transitions
    local hp_frac = self.hp / self.max_hp
    if hp_frac < 0.4 and self.phase < 3 then
        self.phase = 3
        self.enrage_timer = 0
        self.attack_cooldown = self.attack_cooldown * 0.7
        self.speed = self.speed * 1.3
        self.damage = self.damage * 1.25
        Particles.emit_ring(self.x, self.y, {1, 0.5, 0}, 40)
        Camera.shake(8)
        Game.setMessage("BOSS ENRAGED!", 2.0)
    elseif hp_frac < 0.7 and self.phase < 2 then
        self.phase = 2
        self.attack_cooldown = self.attack_cooldown * 0.85
        self.speed = self.speed * 1.15
        Particles.emit_ring(self.x, self.y, {0.8, 0.2, 1}, 30)
        Camera.shake(5)
        Game.setMessage("BOSS PHASE 2", 2.0)
    end

    if self.hp <= 0 then
        self.active = false
        self.defeated = true
        Player.kills = Player.kills + 1

        -- Big explosion
        Particles.emit_death(self.x, self.y, {1, 1, 0.5})
        Particles.emit_death(self.x, self.y, self.color)
        Particles.emit_ring(self.x, self.y, {1, 1, 1}, 50)
        Camera.shake(15)

        -- Reward
        local xp_reward = 100 + self.boss_num * 50
        for _ = 1, 6 do
            Collectibles.spawn_xp(
                self.x + (math.random() - 0.5) * 60,
                self.y + (math.random() - 0.5) * 60,
                xp_reward / 6,
                CONFIG.combat.xp_orbs.large.color,
                CONFIG.combat.xp_orbs.large.speed
            )
        end
        -- HP drops
        for _ = 1, 2 do
            Collectibles.spawn_hp(self.x + (math.random() - 0.5) * 40, self.y + (math.random() - 0.5) * 40)
        end

        -- Boss kill tracking
        Player.bosses_killed_this_run = (Player.bosses_killed_this_run or 0) + 1

        -- Shard reward (meta currency)
        local boss_shards = 20 + self.boss_num * 10
        Player.void_shards = Player.void_shards + boss_shards
        CONFIG.meta.shards = CONFIG.meta.shards + boss_shards

        -- Play victory sound
        if audio and audio.victory then
            audio.victory()
        end

        Game.setMessage("BOSS DEFEATED!", 3.0)
        Boss.defeated = Boss.defeated + 1
        Boss.active = false
        Boss.current = nil

        -- Force end of wave
        Game.wave_state = "rest"

        return amount
    end
    return amount
end

function Boss.update(dt)
    if not Boss.active or not Boss.current then return end
    local b = Boss.current
    if not b.active then return end

    b.aura_phase = b.aura_phase + dt * 2
    if b.hit_flash > 0 then b.hit_flash = b.hit_flash - dt end

    -- Slow / stun
    local spd_mult = (b.slow_timer > 0) and 0.5 or 1.0
    if b.stunned then spd_mult = 0 end

    -- Move toward player
    local px, py = Player.x, Player.y
    local dx = px - b.x
    local dy = py - b.y
    local dist = math.sqrt(dx * dx + dy * dy)

    if dist > 0 then
        -- Boss prefers to stay at mid range
        if dist > 180 then
            b.x = b.x + (dx / dist) * b.speed * spd_mult * dt
            b.y = b.y + (dy / dist) * b.speed * spd_mult * dt
        elseif dist < 80 then
            b.x = b.x - (dx / dist) * b.speed * spd_mult * dt * 0.3
            b.y = b.y - (dy / dist) * b.speed * spd_mult * dt * 0.3
        end
    end

    -- Attacks
    b.attack_timer = b.attack_timer - dt
    if b.attack_timer <= 0 and Player.active then
        b.attack_timer = b.attack_cooldown

        local patterns = {"charge", "radial", "summon", "beam"}
        local chosen = patterns[math.random(#patterns)]

        if chosen == "charge" then
            -- Charge toward player
            local angle = math.atan2(py - b.y, px - b.x)
            local charge_speed = 500 + b.tier * 100
            b.x = b.x + math.cos(angle) * charge_speed * 0.15
            b.y = b.y + math.sin(angle) * charge_speed * 0.15
            Particles.emit_ring(b.x, b.y, {1, 0.5, 0}, 16)
            -- Damage player if close
            if dist < 60 then
                Player.take_damage(b.damage * 1.5, "physical")
            end

        elseif chosen == "radial" then
            -- Radial projectile burst
            local count = 8 + b.tier * 4
            for i = 1, count do
                local angle = (i / count) * math.pi * 2
                local spd = 250 + b.tier * 50
                local proj = {
                    x = b.x, y = b.y,
                    vx = math.cos(angle) * spd,
                    vy = math.sin(angle) * spd,
                    damage = b.damage * 0.6,
                    size = 5,
                    life = 3.0,
                    max_life = 3.0,
                    dmg_type = "void",
                    dmg_color = {0.6, 0.2, 0.9, 1},
                    shape = "orb",
                    trail_color = {0.6, 0.2, 0.9},
                    hits_enemies = false,
                    hits_player = true,
                }
                Projectiles.add(proj)
            end
            Particles.emit_ring(b.x, b.y, {0.6, 0.2, 0.9}, 20)

        elseif chosen == "summon" then
            -- Summon minions
            local count = 3 + b.tier * 2
            for i = 1, count do
                local angle = math.random() * math.pi * 2
                local sx = b.x + math.cos(angle) * 80
                local sy = b.y + math.sin(angle) * 80
                local types = {"drone", "spitter", "stalker"}
                local e = Enemies.spawn(types[math.random(#types)], sx, sy, Game.wave)
                e.invulnerable = false
            end
            Particles.emit_ring(b.x, b.y, {0.5, 0.1, 0.8}, 20)

        elseif chosen == "beam" then
            -- Aimed beam (projectile line)
            local angle = math.atan2(py - b.y, px - b.x)
            local spd = 600 + b.tier * 100
            local beam_width = 5 + b.tier * 3
            Projectiles.add({
                x = b.x + math.cos(angle) * b.size,
                y = b.y + math.sin(angle) * b.size,
                vx = math.cos(angle) * spd,
                vy = math.sin(angle) * spd,
                damage = b.damage * 0.8,
                size = beam_width,
                life = 2.0,
                max_life = 2.0,
                dmg_type = "void",
                dmg_color = {0.9, 0.3, 0.5, 1},
                shape = "laser",
                trail_color = {0.9, 0.3, 0.5},
                pierce = 99,
                pierce_max = 99,
                hits_enemies = false,
                hits_player = true,
            })
            Camera.shake(3)
        end
    end

    -- Keep in bounds
    b.x = math.max(-Game.world_w/2 + 40, math.min(Game.world_w/2 - 40, b.x))
    b.y = math.max(-Game.world_h/2 + 40, math.min(Game.world_h/2 - 40, b.y))

    -- Contact damage
    if Player.active and Player.iframes <= 0 then
        local pd = math.sqrt((Player.x - b.x)^2 + (Player.y - b.y)^2)
        if pd < Player.size + b.size then
            if Player.thorns > 0 then
                Boss.take_damage(b, Player.thorns, "physical")
            end
            Player.take_damage(b.damage, "physical")
        end
    end
end

function Boss.draw()
    if not Boss.active or not Boss.current then return end
    local b = Boss.current
    if not b.active then return end

    local flash = b.hit_flash > 0 and math.floor(b.hit_flash * 25) % 2 == 0

    if not flash then
        -- Aura
        local aura_size = b.size * (2 + 0.3 * math.sin(b.aura_phase))
        love.graphics.setColor(b.color[1], b.color[2], b.color[3], 0.08 + 0.04 * math.sin(b.aura_phase))
        love.graphics.circle("fill", b.x, b.y, aura_size)
        love.graphics.setColor(b.color[1], b.color[2], b.color[3], 0.25)
        love.graphics.circle("line", b.x, b.y, aura_size * 0.9)

        -- Body
        love.graphics.setColor(b.color[1], b.color[2], b.color[3], 0.9)
        -- Hexagonal body
        local sides = 6
        local points = {}
        for i = 1, sides do
            local angle = (i / sides) * math.pi * 2 + b.aura_phase * 0.5
            table.insert(points, b.x + math.cos(angle) * b.size)
            table.insert(points, b.y + math.sin(angle) * b.size)
        end
        love.graphics.polygon("fill", points)

        -- Inner glow
        love.graphics.setColor(1, 1, 1, 0.15)
        love.graphics.circle("fill", b.x, b.y, b.size * 0.4)

        -- Eyes
        love.graphics.setColor(1, 0.1, 0.1, 0.9)
        love.graphics.circle("fill", b.x - b.size * 0.3, b.y - b.size * 0.2, 4)
        love.graphics.circle("fill", b.x + b.size * 0.3, b.y - b.size * 0.2, 4)
        love.graphics.setColor(1, 1, 1, 0.6)
        love.graphics.circle("fill", b.x - b.size * 0.3, b.y - b.size * 0.2, 2)
        love.graphics.circle("fill", b.x + b.size * 0.3, b.y - b.size * 0.2, 2)

        -- Crown / horns for higher tiers
        if b.tier >= 2 then
            love.graphics.setColor(b.color[1] * 0.8, b.color[2] * 0.8, 1, 0.8)
            love.graphics.polygon("fill",
                b.x - b.size * 0.5, b.y - b.size * 0.7,
                b.x, b.y - b.size * 1.2,
                b.x + b.size * 0.5, b.y - b.size * 0.7)
        end
        if b.tier >= 3 then
            love.graphics.setColor(1, 0.5, 0, 0.7)
            love.graphics.circle("fill", b.x, b.y - b.size * 1.3, 5)
        end

        -- HP bar (large)
        local bar_w = 120
        local bar_h = 8
        local frac = b.hp / b.max_hp
        local bx = b.x - bar_w / 2
        local by = b.y - b.size - 18

        love.graphics.setColor(0.1, 0.1, 0.1, 0.8)
        love.graphics.rectangle("fill", bx, by, bar_w, bar_h)
        local c = frac > 0.5 and {0.2, 1, 0.3} or (frac > 0.25 and {1, 0.8, 0.1} or {1, 0.2, 0.2})
        love.graphics.setColor(c)
        love.graphics.rectangle("fill", bx + 1, by + 1, (bar_w - 2) * frac, bar_h - 2)

        -- Name
        love.graphics.setColor(b.color[1], b.color[2], b.color[3], 0.8)
        love.graphics.printf(b.name, b.x - 80, by - 16, 160, "center")
    end
end

return Boss
