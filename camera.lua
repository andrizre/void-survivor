--============================================================================
-- Camera system with screen shake
--============================================================================

Camera = {
    x = 0,
    y = 0,
    shake_x = 0,
    shake_y = 0,
    shake_intensity = 0,
    target_x = 0,
    target_y = 0,
    locked = false,
}

function Camera.init()
    local w, h = love.graphics.getDimensions()
    Camera.x = -CONFIG.screen.w / 2
    Camera.y = -CONFIG.screen.h / 2
    Camera.target_x = 0
    Camera.target_y = 0
end

function Camera.update(dt)
    -- Smooth follow
    local lx, ly = 0, 0
    if Player and Player.active then
        lx, ly = Player.x, Player.y
    end
    Camera.target_x = -lx + CONFIG.screen.w / 2
    Camera.target_y = -ly + CONFIG.screen.h / 2

    Camera.x = Camera.x + (Camera.target_x - Camera.x) * 10 * dt
    Camera.y = Camera.y + (Camera.target_y - Camera.y) * 10 * dt

    -- Screen shake decay
    if Camera.shake_intensity > 0.5 then
        Camera.shake_intensity = Camera.shake_intensity -
            CONFIG.camera.shake_decay * dt * 60
    else
        Camera.shake_intensity = 0
    end

    local si = Camera.shake_intensity
    Camera.shake_x = (math.random() - 0.5) * 2 * si
    Camera.shake_y = (math.random() - 0.5) * 2 * si
end

function Camera.shake(amount)
    Camera.shake_intensity = math.min(
        Camera.shake_intensity + (amount or CONFIG.camera.shake_intensity),
        20
    )
end

function Camera.apply()
    love.graphics.push()
    love.graphics.translate(
        math.floor(Camera.x + Camera.shake_x),
        math.floor(Camera.y + Camera.shake_y)
    )
end

function Camera.release()
    love.graphics.pop()
end

function Camera.world_to_screen(wx, wy)
    return wx + Camera.x + Camera.shake_x, wy + Camera.y + Camera.shake_y
end

function Camera.screen_to_world(sx, sy)
    return sx - Camera.x - Camera.shake_x, sy - Camera.y - Camera.shake_y
end

function Camera.draw_border(world_w, world_h)
    -- Draw a faint border showing the world boundary
    love.graphics.setColor(0.4, 0.1, 0.6, 0.3)
    love.graphics.setLineWidth(3)
    love.graphics.rectangle("line", -world_w/2, -world_h/2, world_w, world_h)
    love.graphics.setLineWidth(1)
    love.graphics.setColor(1,1,1,1)
end

return Camera
