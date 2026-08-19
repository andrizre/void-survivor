--============================================================================
-- Void Survivor
-- A dark-theme survivor-style game made with LÖVE2D
--============================================================================

function love.load()
    math.randomseed(os.time())

    -- Load all game modules
    require("constants")
    require("particles")
    require("camera")
    require("player")
    require("enemies")
    require("projectile")
    require("weapons")
    require("collectibles")
    require("upgrades")
    require("boss")
    ScreenEffects = require("screeneffects")
    Events = require("events")
    audio = require("audio")
    require("ui")
    require("game")

    Game.init()
end

function love.update(dt)
    Game.update(dt)
end

function love.draw()
    Game.draw()
end

function love.keypressed(key)
    Game.keypressed(key)
end

function love.mousepressed(x, y, button)
    Game.mousepressed(x, y, button)
end

function love.resize(w, h)
    if ui and ui.resize then
        ui.resize(w, h)
    end
end
