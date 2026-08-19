--============================================================================
-- UI: HUD, menus, damage numbers, minimap, messages
--============================================================================

ui = {}

function ui.init()
    ui.state = "menu"  -- menu, playing, gameover
    ui.res_x, ui.res_y = love.graphics.getDimensions()

    -- Fonts
    ui.fonts = {
        title  = love.graphics.newFont(48),
        big     = love.graphics.newFont(32),
        medium  = love.graphics.newFont(20),
        small   = love.graphics.newFont(14),
        tiny    = love.graphics.newFont(11),
        mono    = love.graphics.newFont(12),
    }

    ui.flash_timer = 0
    ui.particles_fps = 0
end

function ui.resize(w, h)
    ui.res_x, ui.res_y = w, h
end

function ui.draw_menu()
    local sw, sh = ui.res_x, ui.res_y

    -- Background
    love.graphics.setColor(0.05, 0.02, 0.08, 1)
    love.graphics.rectangle("fill", 0, 0, sw, sh)

    -- Animated background particles
    local t = love.timer.getTime()
    love.graphics.setColor(0.4, 0.1, 0.6, 0.15)
    for i = 1, 30 do
        local px = (math.sin(t * 0.3 + i * 1.7) * 0.5 + 0.5) * sw
        local py = (math.cos(t * 0.2 + i * 2.3) * 0.5 + 0.5) * sh
        local ps = 1 + math.sin(t + i) * 0.5 + 1
        love.graphics.circle("fill", px, py, ps)
    end

    -- Title
    love.graphics.setFont(ui.fonts.title)
    love.graphics.setColor(0.65, 0.3, 0.95, 0.9)
    love.graphics.printf("VOID", 0, sh * 0.18, sw, "center")
    love.graphics.setColor(0.9, 0.5, 0.2, 0.8)
    love.graphics.printf("SURVIVOR", 0, sh * 0.26, sw, "center")

    -- Subtitle
    love.graphics.setFont(ui.fonts.small)
    love.graphics.setColor(0.5, 0.5, 0.7, 0.6)
    love.graphics.printf("Survive the endless void. Collect power. Defy oblivion.",
        0, sh * 0.36, sw, "center")

    -- Play button
    local bx, by, bw, bh = sw/2 - 100, sh * 0.46, 200, 45
    local hover = love.mouse.getX() >= bx and love.mouse.getX() <= bx + bw
        and love.mouse.getY() >= by and love.mouse.getY() <= by + bh
    love.graphics.setColor(hover and 0.5 or 0.3, hover and 0.15 or 0.1, hover and 0.6 or 0.15, 0.8)
    love.graphics.rectangle("fill", bx, by, bw, bh, 6)
    love.graphics.setColor(0.7, 0.35, 1, hover and 1 or 0.7)
    love.graphics.setLineWidth(hover and 2 or 1)
    love.graphics.rectangle("line", bx, by, bw, bh, 6)
    love.graphics.setLineWidth(1)

    love.graphics.setFont(ui.fonts.medium)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf("START GAME", 0, by + 10, sw, "center")

    -- Void Forge Button
    local fx, fy, fw, fh = sw/2 - 100, sh * 0.54, 200, 45
    local fhover = love.mouse.getX() >= fx and love.mouse.getX() <= fx + fw
        and love.mouse.getY() >= fy and love.mouse.getY() <= fy + fh
    love.graphics.setColor(fhover and 0.6 or 0.4, fhover and 0.3 or 0.1, fhover and 0.2 or 0.15, 0.8)
    love.graphics.rectangle("fill", fx, fy, fw, fh, 6)
    love.graphics.setColor(1, 0.6, 0.2, fhover and 1 or 0.7)
    love.graphics.setLineWidth(fhover and 2 or 1)
    love.graphics.rectangle("line", fx, fy, fw, fh, 6)
    love.graphics.setLineWidth(1)

    love.graphics.setFont(ui.fonts.medium)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf("VOID FORGE", 0, fy + 10, sw, "center")

    -- How to play
    love.graphics.setFont(ui.fonts.small)
    love.graphics.setColor(0.5, 0.5, 0.7, 0.6)
    love.graphics.printf("WASD: Move  |  Mouse: Aim & Auto-fire  |  Survive!",
        0, sh * 0.66, sw, "center")

    -- Controls
    love.graphics.setFont(ui.fonts.tiny)
    love.graphics.setColor(0.4, 0.4, 0.6, 0.4)
    love.graphics.printf("Level up to unlock powerful upgrades and weapons",
        0, sh * 0.71, sw, "center")
    love.graphics.printf("Boss waves every " .. CONFIG.waves.boss_every .. " waves",
        0, sh * 0.75, sw, "center")

    -- Shards count
    love.graphics.setFont(ui.fonts.small)
    love.graphics.setColor(1, 0.8, 0.3, 0.8)
    love.graphics.printf("Void Shards: " .. (CONFIG.meta.shards or 0), 0, sh * 0.80, sw, "center")

    -- Stats
    love.graphics.setFont(ui.fonts.tiny)
    love.graphics.setColor(0.3, 0.3, 0.5, 0.3)
    local best_wave = Game and Game.highest_wave or 0
    if best_wave > 0 then
        love.graphics.printf("Best: Wave " .. best_wave, 0, sh * 0.85, sw, "center")
    end
end

function ui.draw_hud()
    local sw, sh = ui.res_x, ui.res_y

    -- Health bar (top-left)
    local hp_bar_w = 220
    local hp_bar_h = 18
    local hp_x = 15
    local hp_y = 15

    love.graphics.setColor(0.1, 0.1, 0.15, 0.8)
    love.graphics.rectangle("fill", hp_x, hp_y, hp_bar_w, hp_bar_h, 4)

    local hp_frac = Player.hp / Player.max_hp
    local hp_c = hp_frac > 0.5 and {0.2, 1, 0.3} or (hp_frac > 0.25 and {1, 0.8, 0.1} or {1, 0.2, 0.2})
    love.graphics.setColor(hp_c[1], hp_c[2], hp_c[3], 0.9)
    love.graphics.rectangle("fill", hp_x + 2, hp_y + 2, (hp_bar_w - 4) * hp_frac, hp_bar_h - 4, 3)

    -- HP text
    love.graphics.setFont(ui.fonts.small)
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.printf(math.ceil(Player.hp) .. " / " .. Player.max_hp,
        hp_x + hp_bar_w + 10, hp_y + 1, 100, "left")

    -- Level & XP (top-right)
    love.graphics.setFont(ui.fonts.medium)
    love.graphics.setColor(0.8, 0.6, 1, 0.9)
    local lvl_text = "LV. " .. Player.level
    love.graphics.printf(lvl_text, sw - 150, 12, 140, "right")

    love.graphics.setFont(ui.fonts.small)
    love.graphics.setColor(0.6, 0.6, 0.8, 0.6)
    local xp_text = "XP " .. Player.exp .. " / " .. Player.exp_to_next
    love.graphics.printf(xp_text, sw - 150, 38, 140, "right")

    -- XP bar
    local xp_bar_w = 140
    local xp_bar_h = 4
    local xp_frac = Player.exp / Player.exp_to_next
    love.graphics.setColor(0.15, 0.15, 0.2, 0.7)
    love.graphics.rectangle("fill", sw - 155, 56, xp_bar_w, xp_bar_h, 2)
    love.graphics.setColor(0.6, 0.3, 0.9, 0.8)
    love.graphics.rectangle("fill", sw - 154, 57, (xp_bar_w - 2) * xp_frac, 2, 1)

    -- Wave info (top-center)
    love.graphics.setFont(ui.fonts.big)
    love.graphics.setColor(0.8, 0.7, 0.9, 0.5)
    love.graphics.printf("Wave " .. Game.wave, 0, 8, sw, "center")

    -- Enemy count
    love.graphics.setFont(ui.fonts.small)
    local alive = 0
    for _, e in ipairs(Enemies) do
        if e.active then alive = alive + 1 end
    end
    local boss_active = Boss.active and " | BOSS" or ""
    love.graphics.setColor(0.6, 0.6, 0.7, 0.4)
    love.graphics.printf("Enemies: " .. alive .. boss_active, 0, 42, sw, "center")

    -- Boss HP bar (if boss active)
    if Boss.active and Boss.current then
        local bhp_w = 300
        local bhp_h = 10
        local bhp_x = (sw - bhp_w) / 2
        local bhp_y = sh - 40

        -- Background
        love.graphics.setColor(0.1, 0.1, 0.15, 0.8)
        love.graphics.rectangle("fill", bhp_x, bhp_y, bhp_w, bhp_h, 4)

        local bhp_frac = Boss.current.hp / Boss.current.max_hp
        love.graphics.setColor(0.8, 0.2, 0.3, 0.9)
        love.graphics.rectangle("fill", bhp_x + 2, bhp_y + 2, (bhp_w - 4) * bhp_frac, bhp_h - 4, 3)

        -- Boss name
        love.graphics.setFont(ui.fonts.small)
        love.graphics.setColor(0.9, 0.3, 0.4, 0.8)
        love.graphics.printf(Boss.current.name, bhp_x - 100, bhp_y - 2, 100, "right")
    end

    -- Weapon slots (bottom-left)
    love.graphics.setFont(ui.fonts.tiny)
    for i, wp in ipairs(Player.weapon_slots) do
        local wy = sh - 25 - (i - 1) * 22
        local wc = wp.rarity_color or {1,1,1,1}
        love.graphics.setColor(wc[1], wc[2], wc[3], 0.6)
        love.graphics.printf("[" .. i .. "] " .. wp.name .. " Lv." .. wp.level,
            12, wy, 200, "left")
    end

    -- Armor icon
    if Player.armor > 0 then
        love.graphics.setFont(ui.fonts.tiny)
        love.graphics.setColor(0.3, 0.6, 1, 0.6)
        love.graphics.printf("ARMOR: " .. Player.armor, 12, sh - 80, 100, "left")
    end
    if Player.lifesteal > 0 then
        love.graphics.setFont(ui.fonts.tiny)
        love.graphics.setColor(0.8, 0.3, 1, 0.6)
        love.graphics.printf("LIFESTEAL: " .. math.floor(Player.lifesteal * 100) .. "%", 12, sh - 65, 100, "left")
    end

    -- Wave countdown
    if Game.wave_state == "rest" then
        love.graphics.setFont(ui.fonts.big)
        love.graphics.setColor(1, 0.8, 0.3, 0.7)
        local time_left = math.max(0, Game.rest_timer)
        love.graphics.printf("Next wave in " .. math.ceil(time_left),
            0, sh * 0.35, sw, "center")
    end

    -- Restart hint
    if Game.state == "playing" then
        love.graphics.setFont(ui.fonts.tiny)
        love.graphics.setColor(0.3, 0.3, 0.5, 0.3)
        love.graphics.printf("ESC: Pause", sw - 100, sh - 18, 90, "right")
    end
end

function ui.draw_gameover()
    local sw, sh = ui.res_x, ui.res_y

    -- Dark overlay
    love.graphics.setColor(0, 0, 0, 0.8)
    love.graphics.rectangle("fill", 0, 0, sw, sh)

    -- Title
    love.graphics.setFont(ui.fonts.title)
    love.graphics.setColor(0.8, 0.2, 0.3, 0.9)
    love.graphics.printf("GAME OVER", 0, sh * 0.12, sw, "center")

    -- Stats panel container
    local px, py, pw, ph = sw/2 - 220, sh * 0.22, 440, 220
    love.graphics.setColor(0.1, 0.08, 0.15, 0.8)
    love.graphics.rectangle("fill", px, py, pw, ph, 8)
    love.graphics.setColor(0.3, 0.2, 0.5, 0.5)
    love.graphics.rectangle("line", px, py, pw, ph, 8)

    -- Stats detail text
    love.graphics.setFont(ui.fonts.medium)
    love.graphics.setColor(1, 1, 1, 0.95)
    love.graphics.printf("Run Summary", px, py + 15, pw, "center")

    love.graphics.setFont(ui.fonts.small)
    love.graphics.setColor(0.7, 0.7, 0.8, 0.9)

    local text_y = py + 55
    local function draw_stat_row(label, val, y)
        love.graphics.printf(label, px + 30, y, pw - 60, "left")
        love.graphics.printf(tostring(val), px + 30, y, pw - 60, "right")
    end

    local minutes = math.floor(Game.game_timer / 60)
    local seconds = math.floor(Game.game_timer % 60)
    local time_str = string.format("%02d:%02d", minutes, seconds)

    draw_stat_row("Wave Reached:", Game.wave, text_y)
    draw_stat_row("Player Level:", Player.level, text_y + 24)
    draw_stat_row("Enemies Slain:", Player.kills, text_y + 48)
    draw_stat_row("Bosses Defeated:", Player.bosses_killed_this_run or 0, text_y + 72)
    draw_stat_row("Time Survived:", time_str, text_y + 96)

    -- Shards earned
    love.graphics.setFont(ui.fonts.medium)
    love.graphics.setColor(1, 0.8, 0.3, 0.95)
    love.graphics.printf("Shards Collected: +" .. (Player.void_shards or 0), px, py + 175, pw, "center")

    if Game.highest_wave < Game.wave then
        Game.highest_wave = Game.wave
    end

    love.graphics.setFont(ui.fonts.small)
    love.graphics.setColor(0.6, 0.6, 0.3, 0.7)
    love.graphics.printf("All-time Best: Wave " .. Game.highest_wave, 0, sh * 0.58, sw, "center")

    -- Restart button
    local bx, by, bw, bh = sw/2 - 210, sh * 0.66, 200, 48
    local hover = love.mouse.getX() >= bx and love.mouse.getX() <= bx + bw
        and love.mouse.getY() >= by and love.mouse.getY() <= by + bh
    love.graphics.setColor(hover and 0.4 or 0.2, hover and 0.1 or 0.05, hover and 0.5 or 0.1, 0.8)
    love.graphics.rectangle("fill", bx, by, bw, bh, 6)
    love.graphics.setColor(0.6, 0.3, 0.9, hover and 1 or 0.7)
    love.graphics.setLineWidth(hover and 2 or 1)
    love.graphics.rectangle("line", bx, by, bw, bh, 6)
    love.graphics.setLineWidth(1)
    love.graphics.setFont(ui.fonts.medium)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf("PLAY AGAIN", bx, by + 12, bw, "center")

    -- Menu button
    local mx, my, mw, mh = sw/2 + 10, sh * 0.66, 200, 48
    local mhover = love.mouse.getX() >= mx and love.mouse.getX() <= mx + mw
        and love.mouse.getY() >= my and love.mouse.getY() <= my + mh
    love.graphics.setColor(mhover and 0.3 or 0.15, mhover and 0.05 or 0.02, mhover and 0.35 or 0.08, 0.8)
    love.graphics.rectangle("fill", mx, my, mw, mh, 6)
    love.graphics.setColor(0.4, 0.4, 0.6, mhover and 1 or 0.6)
    love.graphics.setLineWidth(mhover and 2 or 1)
    love.graphics.rectangle("line", mx, my, mw, mh, 6)
    love.graphics.setLineWidth(1)
    love.graphics.setFont(ui.fonts.medium)
    love.graphics.setColor(0.8, 0.8, 1, 1)
    love.graphics.printf("MAIN MENU", mx, my + 12, mw, "center")
end

function ui.draw_message()
    if Game and Game.message_text and Game.message_timer > 0 then
        local alpha = math.min(1, Game.message_timer / 0.5)
        local sw = ui.res_x
        local sh = ui.res_y

        love.graphics.setFont(ui.fonts.big)
        love.graphics.setColor(1, 0.8, 0.2, alpha * 0.9)
        love.graphics.printf(Game.message_text, 0, sh * 0.22, sw, "center")
    end
end

function ui.draw_minimap()
    local sw, sh = ui.res_x, ui.res_y
    local mm_size = 100
    local mm_x = sw - mm_size - 15
    local mm_y = sh - mm_size - 15
    local mm_scale = mm_size / math.max(Game.world_w, Game.world_h)

    -- Background
    love.graphics.setColor(0.05, 0.02, 0.1, 0.6)
    love.graphics.rectangle("fill", mm_x, mm_y, mm_size, mm_size, 4)
    love.graphics.setColor(0.3, 0.1, 0.5, 0.3)
    love.graphics.rectangle("line", mm_x, mm_y, mm_size, mm_size, 4)

    -- Enemies
    for _, e in ipairs(Enemies) do
        if e.active then
            local rx = mm_x + (e.x / Game.world_w + 0.5) * mm_size
            local ry = mm_y + (e.y / Game.world_h + 0.5) * mm_size
            love.graphics.setColor(1, 0.2, 0.2, 0.5)
            love.graphics.circle("fill", rx, ry, 2)
        end
    end

    -- Boss
    if Boss.active and Boss.current then
        local rx = mm_x + (Boss.current.x / Game.world_w + 0.5) * mm_size
        local ry = mm_y + (Boss.current.y / Game.world_h + 0.5) * mm_size
        love.graphics.setColor(1, 0.5, 0, 0.8)
        love.graphics.circle("fill", rx, ry, 4)
    end

    -- XP orbs nearby
    for _, c in ipairs(Collectibles) do
        if c.active then
            local rx = mm_x + (c.x / Game.world_w + 0.5) * mm_size
            local ry = mm_y + (c.y / Game.world_h + 0.5) * mm_size
            if c.type == "xp" then
                love.graphics.setColor(0.4, 1, 0.4, 0.4)
            else
                love.graphics.setColor(0.2, 1, 0.3, 0.5)
            end
            love.graphics.circle("fill", rx, ry, 1.5)
        end
    end

    -- Player
    local prx = mm_x + (Player.x / Game.world_w + 0.5) * mm_size
    local pry = mm_y + (Player.y / Game.world_h + 0.5) * mm_size
    love.graphics.setColor(0.65, 0.3, 0.95, 0.9)
    love.graphics.circle("fill", prx, pry, 3)
    love.graphics.setColor(1, 1, 1, 0.6)
    love.graphics.circle("fill", prx, pry, 1.5)
end

function ui.draw_pause()
    local sw, sh = ui.res_x, ui.res_y
    love.graphics.setColor(0, 0, 0, 0.5)
    love.graphics.rectangle("fill", 0, 0, sw, sh)
    love.graphics.setFont(ui.fonts.big)
    love.graphics.setColor(1, 1, 1, 0.7)
    love.graphics.printf("PAUSED", 0, sh * 0.4, sw, "center")
    love.graphics.setFont(ui.fonts.small)
    love.graphics.setColor(0.6, 0.6, 0.8, 0.5)
    love.graphics.printf("Press ESC to resume", 0, sh * 0.5, sw, "center")
    love.graphics.printf("Press R to restart", 0, sh * 0.55, sw, "center")
    love.graphics.printf("Press Q to quit to menu", 0, sh * 0.60, sw, "center")
end

function ui.draw_forge()
    local sw, sh = ui.res_x, ui.res_y
    local t = love.timer.getTime()

    -- Dark purple backgrounds
    love.graphics.setColor(0.04, 0.02, 0.08, 1)
    love.graphics.rectangle("fill", 0, 0, sw, sh)

    -- Ambient glow
    love.graphics.setColor(0.5, 0.2, 0.8, 0.05 + 0.02 * math.sin(t * 2))
    love.graphics.circle("fill", sw/2, sh/2, 400)

    -- Header
    love.graphics.setFont(ui.fonts.big)
    love.graphics.setColor(1, 0.8, 0.2, 0.9)
    love.graphics.printf("VOID FORGE", 0, sh * 0.05, sw, "center")

    love.graphics.setFont(ui.fonts.small)
    love.graphics.setColor(0.6, 0.6, 0.8, 0.6)
    love.graphics.printf("Spend permanent shards to forge ultimate power", 0, sh * 0.10, sw, "center")

    -- Currency
    love.graphics.setFont(ui.fonts.medium)
    love.graphics.setColor(1, 0.8, 0.3, 0.9)
    love.graphics.printf("Void Shards: " .. (CONFIG.meta.shards or 0), 0, sh * 0.14, sw, "center")

    -- Cards Layout (Grid Layout: Row 1 = 3 cards, Row 2 = 2 cards)
    local up_keys = {"max_hp", "speed", "damage", "magnet", "regen"}
    local card_w = 190
    local card_h = 160
    local gap = 20

    for i, key in ipairs(up_keys) do
        local up = CONFIG.meta.upgrades[key]
        local cx, cy
        if i <= 3 then
            -- Row 1: 3 cards
            local total_w = 3 * card_w + 2 * gap
            local start_x = (sw - total_w) / 2
            cx = start_x + (i - 1) * (card_w + gap)
            cy = sh * 0.22
        else
            -- Row 2: 2 cards
            local total_w = 2 * card_w + 1 * gap
            local start_x = (sw - total_w) / 2
            cx = start_x + (i - 4) * (card_w + gap)
            cy = sh * 0.50
        end

        -- Hover checks
        local mx, my = love.mouse.getPosition()
        local hover = mx >= cx and mx <= cx + card_w and my >= cy and my <= cy + card_h

        -- Card background
        love.graphics.setColor(0.1, 0.08, 0.15, hover and 0.95 or 0.85)
        love.graphics.rectangle("fill", cx, cy, card_w, card_h, 8)

        -- Border
        if hover then
            love.graphics.setColor(1, 0.8, 0.3, 0.8)
        else
            love.graphics.setColor(0.4, 0.2, 0.6, 0.4)
        end
        love.graphics.setLineWidth(hover and 2 or 1)
        love.graphics.rectangle("line", cx, cy, card_w, card_h, 8)
        love.graphics.setLineWidth(1)

        -- Upgrade Name
        love.graphics.setFont(ui.fonts.medium)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(up.name, cx + 10, cy + 12, card_w - 20, "center")

        -- Desc
        love.graphics.setFont(ui.fonts.small)
        love.graphics.setColor(0.7, 0.7, 0.9, 0.8)
        love.graphics.printf(up.desc, cx + 10, cy + 38, card_w - 20, "center")

        -- Level indicator (draw stars/blocks)
        love.graphics.setFont(ui.fonts.tiny)
        love.graphics.setColor(0.5, 0.8, 1, 0.9)
        love.graphics.printf("Level: " .. up.level .. " / " .. up.max_level, cx + 10, cy + 68, card_w - 20, "center")

        -- Level blocks indicator
        local block_w = (card_w - 30) / up.max_level
        local bx = cx + 15
        local by = cy + 88
        love.graphics.setColor(0.2, 0.2, 0.3, 0.8)
        love.graphics.rectangle("fill", bx, by, card_w - 30, 6, 1.5)
        love.graphics.setColor(0.3, 0.7, 1, 0.9)
        love.graphics.rectangle("fill", bx, by, block_w * up.level, 6, 1.5)

        -- Purchase Button
        local btn_y = cy + 110
        local btn_h = 35
        local btn_w = card_w - 30
        local btn_x = cx + 15
        local btn_hover = mx >= btn_x and mx <= btn_x + btn_w and my >= btn_y and my <= btn_y + btn_h
        local maxed = up.level >= up.max_level
        local cost = up.cost * (1 + up.level * 0.5)

        if maxed then
            love.graphics.setColor(0.2, 0.2, 0.2, 0.6)
            love.graphics.rectangle("fill", btn_x, btn_y, btn_w, btn_h, 4)
            love.graphics.setFont(ui.fonts.small)
            love.graphics.setColor(0.5, 0.5, 0.5, 1)
            love.graphics.printf("MAXED", btn_x, btn_y + 8, btn_w, "center")
        else
            local can_buy = CONFIG.meta.shards >= cost
            if btn_hover and can_buy then
                love.graphics.setColor(0.3, 0.6, 0.2, 0.95)
            elseif can_buy then
                love.graphics.setColor(0.2, 0.45, 0.15, 0.85)
            else
                love.graphics.setColor(0.4, 0.15, 0.15, 0.6)
            end
            love.graphics.rectangle("fill", btn_x, btn_y, btn_w, btn_h, 4)

            -- Border (unpacking/using individual parameters for color compatibility)
            if can_buy then
                love.graphics.setColor(0.4, 0.8, 0.2, 0.8)
            else
                love.graphics.setColor(0.6, 0.2, 0.2, 0.5)
            end
            love.graphics.rectangle("line", btn_x, btn_y, btn_w, btn_h, 4)

            -- Text cost
            love.graphics.setFont(ui.fonts.small)
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.printf("FORGE (" .. math.floor(cost) .. ")", btn_x, btn_y + 8, btn_w, "center")
        end
    end

    -- Back Button
    local bx, by, bw, bh = sw/2 - 80, sh * 0.78, 160, 45
    local bhover = love.mouse.getX() >= bx and love.mouse.getX() <= bx + bw
        and love.mouse.getY() >= by and love.mouse.getY() <= by + bh
    love.graphics.setColor(bhover and 0.4 or 0.2, bhover and 0.4 or 0.2, bhover and 0.5 or 0.3, 0.8)
    love.graphics.rectangle("fill", bx, by, bw, bh, 6)
    love.graphics.setColor(0.7, 0.7, 0.9, bhover and 1 or 0.7)
    love.graphics.rectangle("line", bx, by, bw, bh, 6)
    love.graphics.setFont(ui.fonts.medium)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf("BACK", 0, by + 10, sw, "center")
end

function ui.draw_particles_counter()
    -- Only for debug (not rendered normally)
end

-- Main draw dispatcher
function ui.draw()
    if ui.state == "menu" then
        ui.draw_menu()
    elseif ui.state == "forge" then
        ui.draw_forge()
    elseif ui.state == "playing" then
        -- World is drawn by Game.draw (with camera)
        -- HUD overlay
        ui.draw_hud()
        ui.draw_message()
        ui.draw_minimap()
    elseif ui.state == "gameover" then
        ui.draw_gameover()
    end
end

return ui
