-- How the mouse steers and Fires, on a stand-in for Nekomata's input.

local Controls = require("src.controls")
local Devices = require("src.devices")
local Mouse = require("src.mouse")
local T = require("tests.support")

local NO_GAMEPAD = Devices.new()

local tests = {}

local ONE_PLAYER, TWO_PLAYERS = { "player", "cpu" }, { "player", "player" }
local MIDDLE_Y, UNIT = 135, 12 -- the middle of the screen, and a Court unit in pixels

-- Runs `play(device)` with a stand-in for Nekomata's input: `device` has the pointer at `x` and
-- `y`, the mouse button `held` or `clicked`, and the `keys` held.
local function with_mouse(play)
  local real = input
  local device = { x = 100, y = MIDDLE_Y, held = false, clicked = false, keys = {}, cursor = true }
  input = setmetatable({
    mouse = function() return device.x, device.y end,
    mouse_held = function(button) return button == real.MOUSE_LEFT and device.held end,
    mouse_pressed = function(button) return button == real.MOUSE_LEFT and device.clicked end,
    key_held = function(key) return device.keys[key] or false end,
    key_pressed = function() return false end,
    set_mouse_visible = function(visible) device.cursor = visible end,
    set_mouse_grabbed = function(grabbed) device.grabbed = grabbed end,
    mouse_visible = function() return device.cursor end,
  }, { __index = real })
  local ok, message = pcall(play, device)
  input = real
  if not ok then error(message, 0) end
end

tests["the mouse steers from the first time it moves, to where the pointer is"] = function()
  with_mouse(function(device)
    local mouse = Mouse.new(1)
    T.equal(Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse)[1].aim, nil, "before it moves")
    device.y = MIDDLE_Y + 3 * UNIT
    T.equal(Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse)[1].aim, 3)
    T.equal(Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse)[1].aim, 3, "once it's still")
  end)
end

tests["a movement key takes over from the mouse until it moves again"] = function()
  with_mouse(function(device)
    local mouse = Mouse.new(1)
    Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse)
    device.y = MIDDLE_Y + UNIT
    Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse)
    device.keys[input.KEY_W], device.y = true, MIDDLE_Y + 2 * UNIT
    local held = Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse)[1]
    T.equal(held.dir, -1)
    T.equal(held.aim, nil, "with the key held")
    device.keys[input.KEY_W] = nil
    T.equal(Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse)[1].aim, nil, "with the key let go")
    device.y = MIDDLE_Y - UNIT
    T.equal(Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse)[1].aim, -1)
  end)
end

tests["the mouse is only its player's, and no one's when no one has it or the CPU plays that side"] = function()
  with_mouse(function(device)
    device.held = true
    for _, case in ipairs({
      { TWO_PLAYERS, 1, true, false }, { TWO_PLAYERS, 2, false, true },
      { TWO_PLAYERS, 0, false, false }, { ONE_PLAYER, 2, false, false },
    }) do
      local mouse = Mouse.new(case[2])
      Controls.read(NO_GAMEPAD, case[1], mouse)
      device.y = device.y + 1
      local inputs = Controls.read(NO_GAMEPAD, case[1], mouse)
      for player = 1, 2 do
        T.equal(inputs[player].fire, case[2 + player], "player " .. player .. "'s Fire with the mouse at " .. case[2])
        T.equal(inputs[player].aim ~= nil, case[2 + player], "player " .. player .. "'s aim")
      end
    end
  end)
end

tests["a click plays again, for whoever has the mouse"] = function()
  with_mouse(function(device)
    device.clicked = true
    T.equal(Controls.fire_pressed(NO_GAMEPAD, ONE_PLAYER, Mouse.new(1)), true)
    T.equal(Controls.fire_pressed(NO_GAMEPAD, TWO_PLAYERS, Mouse.new(2)), true)
    T.equal(Controls.fire_pressed(NO_GAMEPAD, ONE_PLAYER, Mouse.new(2)), false)
    T.equal(Controls.fire_pressed(NO_GAMEPAD, TWO_PLAYERS, Mouse.new(0)), false)
  end)
end

tests["the cursor hides while the mouse plays, and shows in the menus and the pause menu"] = function()
  with_mouse(function(device)
    Mouse.show_cursor(nil)
    T.equal(device.cursor, true, "on the title of a fresh game")
    local mouse = Mouse.new(1)
    Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse)
    Mouse.show_cursor(mouse)
    T.equal(device.cursor, false, "in play")
    Mouse.show_cursor(mouse) -- a frame drawn with nothing read
    T.equal(device.cursor, true, "when play stands still")
    Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse)
    Mouse.show_cursor(mouse)
    T.equal(device.cursor, false, "back in play")
    local keys_only = Mouse.new(0)
    Controls.read(NO_GAMEPAD, ONE_PLAYER, keys_only)
    Mouse.show_cursor(keys_only)
    T.equal(device.cursor, true, "in play with no one on the mouse")
  end)
end

tests["the pointer is kept inside the game while the mouse plays, and nowhere else"] = function()
  with_mouse(function(device)
    Mouse.keep_inside(nil)
    T.equal(device.grabbed, false, "on the title of a fresh game")
    for _, case in ipairs({ { 1, true }, { 0, false } }) do
      local mouse = Mouse.new(case[1])
      Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse)
      Mouse.keep_inside(mouse)
      T.equal(device.grabbed, case[2], "in play, with the mouse player " .. case[1] .. "'s")
      Mouse.show_cursor(mouse)
      Mouse.keep_inside(mouse) -- a frame with nothing read
      T.equal(device.grabbed, false, "once play is over")
    end
  end)
end

return tests
