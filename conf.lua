--============================================================================
-- LÖVE2D Configuration
--============================================================================

function love.conf(t)
    t.window.title = "VOID SURVIVOR"
    t.window.width = 1280
    t.window.height = 720
    t.window.resizable = true
    t.window.minwidth = 800
    t.window.minheight = 480
    t.window.vsync = 1
    t.window.msaa = 4
    t.console = false
end
