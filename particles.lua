--============================================================================
-- Particle engine
--============================================================================

Particles = {
    systems = {},
    next_id = 0,
}

-- Particle presets / emitters
local function spawn_burst(ps, count, x, y, color, speed, life, size_range)
    for i = 1, count do
        local angle = math.random() * math.pi * 2
        local spd = speed * (0.5 + math.random() * 0.5)
        local sz = size_range and (size_range[1] + math.random() * (size_range[2] - size_range[1])) or 3
        table.insert(ps, {
            x = x, y = y,
            vx = math.cos(angle) * spd,
            vy = math.sin(angle) * spd,
            life = life * (0.6 + math.random() * 0.4),
            max_life = life,
            color = {color[1], color[2], color[3], 1},
            size = sz,
            start_size = sz,
            decay = 0.97,
            gravity = 0,
        })
    end
end

-- Short-lived spark-like particles
function Particles.emit_spark(x, y, color, count, speed)
    count = count or 12
    speed = speed or 200
    local life = 0.4 + math.random() * 0.3
    spawn_burst(Particles.systems, count, x, y, color, speed, life, {2, 5})
end

-- Longer-lived heavy particles
function Particles.emit_heavy(x, y, color, count, speed)
    count = count or 20
    speed = speed or 150
    local life = 0.8 + math.random() * 0.5
    spawn_burst(Particles.systems, count, x, y, color, speed, life, {3, 8})
end

-- Trail particles (attached to moving objects)
function Particles.emit_trail(x, y, color, count)
    count = count or 3
    local life = 0.3 + math.random() * 0.2
    spawn_burst(Particles.systems, count, x, y, color, 50, life, {1, 3})
end

-- Ring explosion (expanding ring + sparks)
function Particles.emit_ring(x, y, color, count)
    count = count or 30
    local life = 0.6
    for i = 1, count do
        local angle = (i / count) * math.pi * 2
        local spd = 120 + math.random() * 80
        table.insert(Particles.systems, {
            x = x, y = y,
            vx = math.cos(angle) * spd,
            vy = math.sin(angle) * spd,
            life = life,
            max_life = life,
            color = {color[1], color[2], color[3], 0.9},
            size = 2 + math.random() * 3,
            start_size = 2 + math.random() * 3,
            decay = 0.96,
            gravity = 0,
        })
    end
end

-- Death explosion (large dramatic burst)
function Particles.emit_death(x, y, color)
    Particles.emit_heavy(x, y, color, 30, 250)
    Particles.emit_ring(x, y, color, 24)
    Particles.emit_spark(x, y, color, 15, 300)
end

function Particles.emit_level_up(x, y)
    local color = {1, 0.8, 0.2}
    for i = 1, 60 do
        local angle = (i / 60) * math.pi * 2
        local spd = 100 + math.random() * 150
        table.insert(Particles.systems, {
            x = x, y = y,
            vx = math.cos(angle) * spd,
            vy = math.sin(angle) * spd,
            life = 0.8 + math.random() * 0.6,
            max_life = 1.4,
            color = {color[1], color[2], color[3], 1},
            size = 3 + math.random() * 4,
            start_size = 3 + math.random() * 4,
            decay = 0.97,
            gravity = -20,
        })
    end
end

function Particles.emit_text_popup(x, y, text, color)
    table.insert(Particles.systems, {
        x = x, y = y,
        vx = 0, vy = -80,
        life = 1.2,
        max_life = 1.2,
        color = color,
        size = 16,
        start_size = 16,
        text = text,
        decay = 1,
        gravity = 0,
    })
end

function Particles.update(dt)
    local ps = Particles.systems
    local alive = {}
    for _, p in ipairs(ps) do
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        p.vy = p.vy + (p.gravity or 0) * dt
        p.vx = p.vx * (p.decay or 1)
        p.vy = p.vy * (p.decay or 1)
        p.life = p.life - dt
        if p.life > 0 then
            table.insert(alive, p)
        end
    end
    Particles.systems = alive
end

function Particles.draw()
    local ps = Particles.systems
    for _, p in ipairs(ps) do
        local alpha = math.max(0, p.life / (p.max_life or 1))
        local sz = p.start_size * (0.3 + 0.7 * alpha)
        if p.text then
            -- Text popup
            love.graphics.setColor(p.color[1], p.color[2], p.color[3], alpha)
            local font = love.graphics.getFont()
            local tw = font:getWidth(p.text)
            love.graphics.printf(p.text, p.x - tw/2, p.y, tw, "center")
        else
            love.graphics.setColor(p.color[1], p.color[2], p.color[3], alpha)
            love.graphics.circle("fill", p.x, p.y, sz)
        end
    end
end

return Particles
