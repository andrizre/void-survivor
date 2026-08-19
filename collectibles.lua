--============================================================================
-- Collectibles: XP orbs & HP drops
--============================================================================

Collectibles = {}

function Collectibles.spawn_xp(x, y, value, color, speed)
    table.insert(Collectibles, {
        x = x, y = y,
        value = value,
        color = color or {0.6, 1.0, 0.6},
        speed = speed or 400,
        size = value > 20 and 6 or (value > 10 and 4 or 3),
        active = true,
        bob_phase = math.random() * math.pi * 2,
        type = "xp",
    })
end

function Collectibles.spawn_hp(x, y)
    table.insert(Collectibles, {
        x = x, y = y,
        value = 20,
        color = {0.2, 1.0, 0.3},
        speed = 200,
        size = 7,
        active = true,
        bob_phase = math.random() * math.pi * 2,
        type = "hp",
    })
end

function Collectibles.update(dt)
    local px, py = Player.x, Player.y
    local magnet_range = CONFIG.combat.magnetism + Player.magnet_bonus * 40

    for i = #Collectibles, 1, -1 do
        local c = Collectibles[i]
        if not c.active then
            table.remove(Collectibles, i)
        else
            c.bob_phase = (c.bob_phase or 0) + dt * 3

            -- Magnet toward player
            local dx = px - c.x
            local dy = py - c.y
            local dist = math.sqrt(dx * dx + dy * dy)

            if dist < magnet_range then
                local pull = math.min(1, 1 - dist / magnet_range)
                local speed = c.speed * pull * dt
                if dist > 0 then
                    c.x = c.x + (dx / dist) * speed
                    c.y = c.y + (dy / dist) * speed
                end

                -- Collect
                if dist < Player.size + c.size then
                    -- Play pickup sound
                    if audio and audio.pickup then
                        audio.pickup()
                    end

                    if c.type == "xp" then
                        local leveled = Player.add_exp(c.value)
                        if not leveled then
                            Particles.emit_text_popup(c.x, c.y - 10,
                                "+"..c.value.." XP", {0.6, 1, 0.6, 1})
                        end
                    elseif c.type == "hp" then
                        Player.heal(c.value)
                    end
                    Particles.emit_spark(c.x, c.y, c.color, 4, 100)
                    c.active = false
                end
            end
        end
    end
end

function Collectibles.draw()
    local t = love.timer.getTime()

    for _, c in ipairs(Collectibles) do
        if not c.active then goto continue end

        local bob = math.sin(c.bob_phase) * 2
        local draw_y = c.y + bob

        if c.type == "xp" then
            local glow = 0.5 + 0.3 * math.sin(t * 2 + c.bob_phase)
            love.graphics.setColor(c.color[1], c.color[2], c.color[3], glow * 0.3)
            love.graphics.circle("fill", c.x, draw_y, c.size * 2)
            love.graphics.setColor(c.color[1], c.color[2], c.color[3], 0.9)
            love.graphics.circle("fill", c.x, draw_y, c.size)
            -- Inner spark
            love.graphics.setColor(1, 1, 1, 0.5)
            love.graphics.circle("fill", c.x, draw_y, c.size * 0.4)
        elseif c.type == "hp" then
            -- Green cross
            love.graphics.setColor(c.color[1], c.color[2], c.color[3], 0.3)
            love.graphics.circle("fill", c.x, draw_y, c.size * 2)
            love.graphics.setColor(c.color[1], c.color[2], c.color[3], 0.9)
            love.graphics.rectangle("fill", c.x - 2, draw_y - c.size * 0.7, 4, c.size * 1.4)
            love.graphics.rectangle("fill", c.x - c.size * 0.7, draw_y - 2, c.size * 1.4, 4)
        end

        ::continue::
    end
end

return Collectibles
