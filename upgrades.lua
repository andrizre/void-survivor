--============================================================================
-- Upgrade system (level-up choices)
--============================================================================

Upgrades = {}

-- Available upgrade definitions
Upgrades.pool = {
    {
        id = "max_hp",
        name = "Vitality",
        icon = "♥",
        description = "Increase max HP by 25",
        rarity = "common",
        apply = function()
            Player.max_hp = Player.max_hp + 25
            Player.hp = math.min(Player.max_hp, Player.hp + 25)
        end,
    },
    {
        id = "speed",
        name = "Swiftness",
        icon = "➤",
        description = "Increase movement speed by 12%",
        rarity = "common",
        apply = function()
            Player.speed = Player.speed * 1.12
        end,
    },
    {
        id = "regen",
        name = "Regeneration",
        icon = "✚",
        description = "Increase HP regen by 2/sec",
        rarity = "common",
        apply = function()
            CONFIG.player.regen = CONFIG.player.regen + 2
        end,
    },
    {
        id = "armor",
        name = "Armor",
        icon = "🛡",
        description = "+2 armor (reduces damage taken)",
        rarity = "uncommon",
        apply = function()
            Player.armor = Player.armor + 2
        end,
    },
    {
        id = "damage",
        name = "Power",
        icon = "⚔",
        description = "Increase all damage by 18%",
        rarity = "common",
        apply = function()
            Player.damage_mult = Player.damage_mult * 1.18
        end,
    },
    {
        id = "attack_speed",
        name = "Alacrity",
        icon = "⚡",
        description = "Increase attack speed by 15%",
        rarity = "uncommon",
        apply = function()
            Player.attack_speed_mult = Player.attack_speed_mult * 0.85
        end,
    },
    {
        id = "area",
        name = "Magnitude",
        icon = "◉",
        description = "Increase area of effect by 15%",
        rarity = "uncommon",
        apply = function()
            Player.area_mult = Player.area_mult * 1.15
        end,
    },
    {
        id = "projectile_speed",
        name = "Velocity",
        icon = "⇨",
        description = "Increase projectile speed by 20%",
        rarity = "common",
        apply = function()
            Player.projectile_speed_mult = Player.projectile_speed_mult * 1.20
        end,
    },
    {
        id = "pierce",
        name = "Penetration",
        icon = "⊶",
        description = "+1 projectile pierce",
        rarity = "rare",
        apply = function()
            Player.pierce_bonus = Player.pierce_bonus + 1
        end,
    },
    {
        id = "magnet",
        name = "Attraction",
        icon = "⌾",
        description = "+40 XP magnet range",
        rarity = "common",
        apply = function()
            Player.magnet_bonus = Player.magnet_bonus + 40
        end,
    },
    {
        id = "dodge",
        name = "Evasion",
        icon = "⊀",
        description = "+5% dodge chance",
        rarity = "rare",
        apply = function()
            Player.dodge_chance = math.min(0.5, Player.dodge_chance + 0.05)
        end,
    },
    {
        id = "lifesteal",
        name = "Siphon",
        icon = "⌇",
        description = "+6% lifesteal",
        rarity = "epic",
        apply = function()
            Player.lifesteal = Player.lifesteal + 0.06
        end,
    },
    {
        id = "thorns",
        name = "Thorns",
        icon = "✦",
        description = "+5 thorns damage to attackers",
        rarity = "uncommon",
        apply = function()
            Player.thorns = Player.thorns + 5
        end,
    },
    {
        id = "bounce",
        name = "Ricochet",
        icon = "↻",
        description = "Projectiles bounce off enemies",
        rarity = "epic",
        apply = function()
            for _, wp in ipairs(Player.weapon_slots) do
                wp.bounce = true
            end
        end,
    },
    {
        id = "homing",
        name = "Homing",
        icon = "⌘",
        description = "+2 homing strength on all weapons",
        rarity = "rare",
        apply = function()
            for _, wp in ipairs(Player.weapon_slots) do
                wp.homing = (wp.homing or 0) + 2
            end
        end,
    },
    {
        id = "exp_bonus",
        name = "Enlightenment",
        icon = "★",
        description = "Start next wave with bonus XP",
        rarity = "uncommon",
        apply = function()
            Player.add_exp(30 + Player.level * 5)
        end,
    },
}

-- Current upgrade choices shown to player
Upgrades.current_choices = {}
Upgrades.active = false

function Upgrades.generate_choices(count)
    count = count or CONFIG.upgrade.cards
    local choices = {}
    local pool = {}

    -- Build weighted pool
    for _, u in ipairs(Upgrades.pool) do
        local weight = 1
        if u.rarity == "uncommon" then weight = 0.6 end
        if u.rarity == "rare" then weight = 0.35 end
        if u.rarity == "epic" then weight = 0.15 end
        if u.rarity == "legendary" then weight = 0.05 end
        -- Slightly increase rare weights if player is higher level
        if Player.level > 15 then
            if u.rarity == "rare" then weight = weight * 1.5 end
            if u.rarity == "epic" then weight = weight * 1.8 end
            if u.rarity == "legendary" then weight = weight * 2.5 end
        end
        table.insert(pool, {upgrade = u, weight = weight})
    end

    -- Weighted random selection (no duplicates)
    local attempts = 0
    while #choices < count and attempts < 50 do
        attempts = attempts + 1
        local total_weight = 0
        for _, p in ipairs(pool) do
            total_weight = total_weight + p.weight
        end
        local roll = math.random() * total_weight
        local cumulative = 0
        for i, p in ipairs(pool) do
            cumulative = cumulative + p.weight
            if roll <= cumulative then
                local already = false
                for _, c in ipairs(choices) do
                    if c.id == p.upgrade.id then already = true; break end
                end
                if not already then
                    table.insert(choices, p.upgrade)
                    table.remove(pool, i)
                end
                break
            end
        end
    end

    -- Also offer weapon level-up if player has weapons
    if #Player.weapon_slots > 0 and #choices < count then
        local r = math.random(#Player.weapon_slots)
        local wp = Player.weapon_slots[r]
        table.insert(choices, {
            id = "weapon_up_" .. r,
            name = wp.name .. " ↑",
            icon = "⇧",
            description = "Level up " .. wp.name .. " (Lv." .. (wp.level+1) .. ")",
            rarity = wp.rarity,
            weapon_idx = r,
            apply = function()
                Weapons.level_up_weapon(wp)
            end,
        })
    end

    -- Offer new weapon if player has fewer than 4
    if #Player.weapon_slots < 4 and #choices < count then
        -- Pick a random weapon not already owned
        local owned = {}
        for _, wp in ipairs(Player.weapon_slots) do owned[wp.id] = true end
        local available = {}
        for id, def in ipairs(Weapons.registry) do
            if not owned[id] then
                table.insert(available, def)
            end
        end
        if #available > 0 then
            local r = math.random(#available)
            local def = available[r]
            table.insert(choices, {
                id = "new_weapon_" .. def.id,
                name = "New: " .. def.name,
                icon = "⚔",
                description = def.description,
                rarity = def.rarity,
                new_weapon_id = def.id,
                apply = function()
                    local inst = Weapons.create_instance(def.id)
                    if inst then
                        table.insert(Player.weapon_slots, inst)
                    end
                end,
            })
        end
    end

    Upgrades.current_choices = choices
    Upgrades.active = #choices > 0
end

function Upgrades.select(index)
    if not Upgrades.active then return end
    local choice = Upgrades.current_choices[index]
    if choice then
        choice.apply()

        -- Recalculate weapon synergies
        if Weapons and Weapons.check_synergies then
            Weapons.check_synergies()
        end

        Upgrades.active = false
        Upgrades.current_choices = {}
        Game.state = "playing"
    end
end

function Upgrades.keypressed(key)
    if not Upgrades.active then return false end

    if key == "1" then Upgrades.select(1); return true end
    if key == "2" then Upgrades.select(2); return true end
    if key == "3" then Upgrades.select(3); return true end
    if key == "escape" or key == "e" then
        -- Skip: close upgrade menu
        Upgrades.active = false
        Upgrades.current_choices = {}
        Game.state = "playing"
        return true
    end
    return false
end

function Upgrades.mousepressed(x, y, button)
    if not Upgrades.active or button ~= 1 then return end

    -- Calculate card positions (same as draw)
    local sw, sh = love.graphics.getDimensions()
    local total_w = #Upgrades.current_choices * CONFIG.upgrade.card_w
        + (#Upgrades.current_choices - 1) * CONFIG.upgrade.gap
    local start_x = (sw - total_w) / 2
    local card_y = (sh - CONFIG.upgrade.card_h) / 2

    for i, _ in ipairs(Upgrades.current_choices) do
        local cx = start_x + (i - 1) * (CONFIG.upgrade.card_w + CONFIG.upgrade.gap)
        local cy = card_y
        if x >= cx and x <= cx + CONFIG.upgrade.card_w
            and y >= cy and y <= cy + CONFIG.upgrade.card_h then
            Upgrades.select(i)
            return
        end
    end
end

function Upgrades.draw()
    if not Upgrades.active then return end

    local sw, sh = love.graphics.getDimensions()

    -- Dark overlay
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", 0, 0, sw, sh)

    -- Title
    love.graphics.setColor(1, 0.8, 0.2, 1)
    local title = "LEVEL " .. Player.level .. " — CHOOSE UPGRADE"
    local font = love.graphics.getFont()
    local tw = font:getWidth(title)
    love.graphics.printf(title, 0, sh * 0.12, sw, "center")

    -- Cards
    local total_w = #Upgrades.current_choices * CONFIG.upgrade.card_w
        + (#Upgrades.current_choices - 1) * CONFIG.upgrade.gap
    local start_x = (sw - total_w) / 2
    local card_y = (sh - CONFIG.upgrade.card_h) / 2

    local mx, my = love.mouse.getPosition()

    for i, choice in ipairs(Upgrades.current_choices) do
        local cx = start_x + (i - 1) * (CONFIG.upgrade.card_w + CONFIG.upgrade.gap)
        local cy = card_y
        local hover = mx >= cx and mx <= cx + CONFIG.upgrade.card_w
            and my >= cy and my <= cy + CONFIG.upgrade.card_h

        -- Juicy hover offset
        if hover then
            cy = cy - 8
        end

        -- Card background
        local rc = CONFIG.rarity[choice.rarity]
        love.graphics.setColor(hover and {0.15, 0.12, 0.22, 0.98} or {0.1, 0.1, 0.15, 0.95})
        love.graphics.rectangle("fill", cx, cy, CONFIG.upgrade.card_w, CONFIG.upgrade.card_h, 8)

        -- Rarity border glow
        local alpha_pulse = hover and (0.6 + 0.4 * math.sin(love.timer.getTime() * 5)) or (0.3 + 0.2 * math.sin(love.timer.getTime() * 2 + i))
        love.graphics.setColor(rc[1], rc[2], rc[3], alpha_pulse)
        love.graphics.setLineWidth(hover and 3 or 2)
        love.graphics.rectangle("line", cx, cy, CONFIG.upgrade.card_w, CONFIG.upgrade.card_h, 8)
        love.graphics.setLineWidth(1)

        -- Rarity text
        love.graphics.setColor(rc[1], rc[2], rc[3], 0.8)
        love.graphics.printf(choice.rarity:upper(), cx, cy + 10, CONFIG.upgrade.card_w, "center")

        -- Icon
        love.graphics.setColor(1, 1, 1, 0.9)
        love.graphics.printf(choice.icon, cx, cy + 35, CONFIG.upgrade.card_w, "center")

        -- Name
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.setNewFont(16)
        love.graphics.printf(choice.name, cx, cy + 75, CONFIG.upgrade.card_w, "center")

        -- Description
        love.graphics.setNewFont(13)
        love.graphics.setColor(0.8, 0.8, 0.9, 0.9)
        love.graphics.printf(choice.description, cx + 15, cy + 120, CONFIG.upgrade.card_w - 30, "center")

        -- Preview Stats on Hover (UX Upgrade)
        if hover then
            love.graphics.setNewFont(11)
            love.graphics.setColor(0.3, 0.7, 1, 0.95)
            local stat_preview = ""
            if choice.id == "max_hp" then
                stat_preview = "Max HP: " .. Player.max_hp .. " -> " .. (Player.max_hp + 25)
            elseif choice.id == "speed" then
                stat_preview = "Speed: " .. math.floor(Player.speed) .. " -> " .. math.floor(Player.speed * 1.12)
            elseif choice.id == "damage" then
                stat_preview = "Dmg Mult: " .. string.format("%.2f", Player.damage_mult) .. " -> " .. string.format("%.2f", Player.damage_mult * 1.18)
            elseif choice.id == "regen" then
                stat_preview = "Regen: " .. CONFIG.player.regen .. " -> " .. (CONFIG.player.regen + 2)
            elseif choice.id == "armor" then
                stat_preview = "Armor: " .. Player.armor .. " -> " .. (Player.armor + 2)
            elseif choice.id == "attack_speed" then
                stat_preview = "Cooldowns: " .. string.format("%.2f", Player.attack_speed_mult) .. "x -> " .. string.format("%.2f", Player.attack_speed_mult * 0.85) .. "x"
            elseif choice.id == "area" then
                stat_preview = "Area: " .. string.format("%.2f", Player.area_mult) .. "x -> " .. string.format("%.2f", Player.area_mult * 1.15) .. "x"
            elseif choice.id == "dodge" then
                stat_preview = "Dodge: " .. math.floor(Player.dodge_chance * 100) .. "% -> " .. math.floor((Player.dodge_chance + 0.05) * 100) .. "%"
            end
            if stat_preview ~= "" then
                love.graphics.printf(stat_preview, cx + 10, cy + 200, CONFIG.upgrade.card_w - 20, "center")
            end
        end

        -- Key hint
        love.graphics.setNewFont(12)
        love.graphics.setColor(0.5, 0.5, 0.6, 0.6)
        love.graphics.printf("[" .. i .. "]", cx, cy + CONFIG.upgrade.card_h - 22, CONFIG.upgrade.card_w, "center")

        -- Reset font
        love.graphics.setNewFont(14)
    end

    -- Skip hint
    love.graphics.setColor(0.5, 0.5, 0.6, 0.5)
    love.graphics.printf("Press ESC or E to skip", 0, sh * 0.82, sw, "center")
end

return Upgrades
