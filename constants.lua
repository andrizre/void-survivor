--============================================================================
-- Constants / Configuration
--============================================================================

CONFIG = {
    -- Window
    screen = { w = 1280, h = 720 },
    title = "VOID SURVIVOR",

    -- Player
    player = {
        speed = 280,
        max_hp = 100,
        size = 16,
        regen = 2,        -- HP regen per 5 seconds
        iframes = 0.5,    -- invincibility frames after hit (seconds)
    },

    -- Combat
    combat = {
        magnetism = 200,  -- XP magnet range (px)
        xp_orbs = {
            small  = { value = 5,  speed = 400, color = {0.6, 1.0, 0.6} },
            medium = { value = 15, speed = 350, color = {0.3, 0.8, 1.0} },
            large  = { value = 50, speed = 300, color = {1.0, 0.4, 1.0} },
        },
    },

    -- Camera
    camera = {
        shake_intensity = 6,
        shake_decay = 6,
    },

    -- Waves
    waves = {
        base_enemies = 6,
        enemies_per_wave = 3,
        spawn_interval = 0.8,   -- seconds between spawns
        rest_time = 3.0,        -- seconds before next wave starts
        wave_prep_time = 2.0,
        boss_every = 5,         -- boss every N waves
    },

    -- Upgrade card layout
    upgrade = {
        cards = 3,
        card_w = 260,
        card_h = 320,
        gap = 20,
    },

    -- Rarity colors
    rarity = {
        common    = {1,1,1,1},
        uncommon  = {0.3,1,0.6,1},
        rare      = {0.4,0.6,1,1},
        epic      = {0.8,0.4,1,1},
        legendary = {1,0.6,0.2,1},
    },

    -- Type colors
    dmg_type_colors = {
        physical  = {1, 0.7, 0.4, 1},
        fire      = {1, 0.3, 0.1, 1},
        ice       = {0.3, 0.7, 1, 1},
        lightning = {1, 1, 0.2, 1},
        void      = {0.6, 0.2, 1, 1},
    },

    -- Damage numbers
    dmg_number = {
        duration = 0.9,
        rise_speed = 60,
    },

    -- Meta progression
    meta = {
        shards = 0,
        upgrades = {
            max_hp = { name = "Vitality Forge", desc = "+25 Max HP", cost = 100, level = 0, max_level = 10,
                apply = function() Player.max_hp = Player.max_hp + 25 end },
            speed = { name = "Wind Forge", desc = "+5% Speed", cost = 80, level = 0, max_level = 10,
                apply = function() Player.speed = Player.speed * 1.05 end },
            damage = { name = "Power Forge", desc = "+8% Base Damage", cost = 120, level = 0, max_level = 10,
                apply = function() Player.damage_mult = Player.damage_mult * 1.08 end },
            magnet = { name = "Magnet Forge", desc = "+20 Magnet Range", cost = 60, level = 0, max_level = 8,
                apply = function() Player.magnet_bonus = Player.magnet_bonus + 20 end },
            regen = { name = "Life Forge", desc = "+1 HP/5s Regen", cost = 90, level = 0, max_level = 8,
                apply = function() CONFIG.player.regen = CONFIG.player.regen + 1 end },
        },
    },
}

-- Entity tags / collision layers
TAGS = {
    player    = 1,
    enemy     = 2,
    projectile = 3,
    collectible = 4,
}
