-- How the mouse steers and Fires, on a stand-in for Nekomata's input.

local Clock = require("src.clock")
local Controls = require("src.controls")
local Devices = require("src.devices")
local Flick = require("src.flick")
local Mouse = require("src.mouse")
local Paddle = require("src.paddle")
local T = require("tests.support")

local NO_GAMEPAD = Devices.new()

local tests = {}

local ONE_PLAYER, TWO_PLAYERS = { "player", "cpu" }, { "player", "player" }
local function new_paddles() return { Paddle.new(-1), Paddle.new(1) } end
local PADDLES = new_paddles() -- for the tests that never move them
local CLOSE = 1e-9
local MIDDLE_Y, UNIT = 135, 12 -- the middle of the screen, and a Court unit in pixels

-- Runs `play(device)` with a stand-in for Nekomata's input: `device` has the pointer at `x` and
-- `y`, `moved` pixels down since the last frame, the mouse button `held` or `clicked`, and the `keys`
-- held. The pointer is `kept` inside the game or free.
local function with_mouse(play)
  local real = input
  local device = { x = 100, y = MIDDLE_Y, moved = 0, held = false, clicked = false, kept = false, keys = {}, cursor = true }
  input = setmetatable({
    mouse = function() return device.x, device.y end,
    mouse_delta = function() return 0, device.moved end,
    mouse_grabbed = function() return device.kept end,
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
    T.equal(Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse, PADDLES)[1].aim, nil, "before it moves")
    device.y = MIDDLE_Y + 3 * UNIT
    T.equal(Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse, PADDLES)[1].aim, 3)
    T.equal(Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse, PADDLES)[1].aim, 3, "once it's still")
  end)
end

tests["a movement key takes over from the mouse until it moves again"] = function()
  with_mouse(function(device)
    local mouse = Mouse.new(1)
    Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse, PADDLES)
    device.y = MIDDLE_Y + UNIT
    Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse, PADDLES)
    device.keys[input.KEY_W], device.y = true, MIDDLE_Y + 2 * UNIT
    local held = Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse, PADDLES)[1]
    T.equal(held.dir, -1)
    T.equal(held.aim, nil, "with the key held")
    device.keys[input.KEY_W] = nil
    T.equal(Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse, PADDLES)[1].aim, nil, "with the key let go")
    device.y = MIDDLE_Y - UNIT
    T.equal(Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse, PADDLES)[1].aim, -1)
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
      Controls.read(NO_GAMEPAD, case[1], mouse, PADDLES)
      device.y = device.y + 1
      local inputs = Controls.read(NO_GAMEPAD, case[1], mouse, PADDLES)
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
    Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse, PADDLES)
    Mouse.show_cursor(mouse)
    T.equal(device.cursor, false, "in play")
    Mouse.show_cursor(mouse) -- a frame drawn with nothing read
    T.equal(device.cursor, true, "when play stands still")
    Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse, PADDLES)
    Mouse.show_cursor(mouse)
    T.equal(device.cursor, false, "back in play")
    local keys_only = Mouse.new(0)
    Controls.read(NO_GAMEPAD, ONE_PLAYER, keys_only, PADDLES)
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
      Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse, PADDLES)
      Mouse.keep_inside(mouse)
      T.equal(device.grabbed, case[2], "in play, with the mouse player " .. case[1] .. "'s")
      Mouse.show_cursor(mouse)
      Mouse.keep_inside(mouse) -- a frame with nothing read
      T.equal(device.grabbed, false, "once play is over")
    end
  end)
end

-- Plays cyan's Paddle with the mouse, the pointer kept inside the game. `move(pixels)` is a frame in which
-- the hand moves that far down. The pointer stops at the sides of the screen, as Nekomata's does.
local function with_kept_mouse(play)
  with_mouse(function(device)
    local mouse, clock, flick, paddles = Mouse.new(1), Clock.new(), Flick.new(), new_paddles()
    local hand = { paddle = paddles[1], twists = {} }
    device.kept = true
    function hand.move(pixels)
      device.moved, device.y = pixels, util.clamp(device.y + pixels, 0, 2 * MIDDLE_Y - 1)
      clock:advance(1 / 60, Controls.read(NO_GAMEPAD, ONE_PLAYER, mouse, paddles), function(inputs, step)
        inputs = flick:inputs({ hitstop = 0, paddles = paddles }, inputs)
        if hand.paddle:step(inputs[1], step).began then table.insert(hand.twists, inputs[1].dir) end
      end)
    end
    function hand.rest(frames)
      for _ = 1, frames do hand.move(0) end
    end
    function hand.flick(pixels)
      device.held = true
      hand.rest(1)
      hand.move(pixels)
      hand.rest(10)
      device.held = false
      hand.rest(60)
    end
    hand.rest(1)
    play(hand, device)
  end)
end

tests["the Paddle moves as far as the mouse, however slowly"] = function()
  with_kept_mouse(function(hand)
    hand.move(UNIT)
    T.near(hand.paddle.z, 1, CLOSE)
    for _ = 1, 8 do hand.move(-UNIT / 4) end
    T.near(hand.paddle.z, -1, CLOSE)
  end)
end

tests["after a Twist and its Swing the Paddle stays where it stood until the mouse moves"] = function()
  with_kept_mouse(function(hand, device)
    hand.move(UNIT)
    device.held = true
    hand.rest(1)
    hand.move(-UNIT)
    T.same_list(hand.twists, { -1 })
    for _ = 1, 10 do hand.move(5) end
    device.held = false
    hand.move(5)
    hand.rest(60)
    T.equal(hand.paddle.stroke:is_upright(), true, "free again")
    T.near(hand.paddle.z, 1, CLOSE)
    hand.move(UNIT)
    T.near(hand.paddle.z, 2, CLOSE, "once the mouse moves")
  end)
end

tests["after a Stagger the Paddle stays where it stood, and a held Fire begins no Twist"] = function()
  with_kept_mouse(function(hand, device)
    hand.move(UNIT)
    hand.paddle:stagger()
    device.held = true
    for _ = 1, 20 do hand.move(5) end
    hand.rest(30)
    T.equal(hand.paddle.stroke:is_upright(), true, "free again")
    T.near(hand.paddle.z, 1, CLOSE)
    T.same_list(hand.twists, {})
  end)
end

tests["flicks the same way each begin a Twist, and the Paddle still reaches both ends"] = function()
  with_kept_mouse(function(hand)
    for _, way in ipairs({ -1, 1 }) do
      hand.twists = {}
      for _ = 1, 6 do hand.flick(way * 60) end
      T.same_list(hand.twists, { way, way, way, way, way, way })
      T.near(hand.paddle.z, 0, CLOSE)
    end
    for _ = 1, 6 do hand.flick(-60) end
    for _ = 1, 20 do hand.move(-UNIT) end
    T.near(hand.paddle.z, -7.5, CLOSE)
    for _ = 1, 20 do hand.move(UNIT) end
    T.near(hand.paddle.z, 7.5, CLOSE)
  end)
end

tests["the mouse takes a longer Paddle to both Walls and no further, and back as soon as it turns"] = function()
  with_kept_mouse(function(hand)
    hand.paddle:resize(3.15)
    for _, way in ipairs({ -1, 1 }) do
      for _ = 1, 20 do hand.move(way * UNIT) end
      T.near(hand.paddle.z, way * 6.45, CLOSE)
      hand.move(-way * UNIT)
      T.near(hand.paddle.z, way * 5.45, CLOSE)
    end
  end)
end

tests["after a movement key the mouse carries on from where the Paddle is"] = function()
  with_kept_mouse(function(hand, device)
    hand.move(UNIT)
    device.keys[input.KEY_W] = true
    hand.rest(20)
    device.keys[input.KEY_W] = nil
    hand.rest(1)
    local stood = hand.paddle.z
    hand.move(UNIT)
    T.near(hand.paddle.z, stood + 1, CLOSE)
  end)
end

tests["the Paddle doesn't move as the pointer is taken or let go"] = function()
  with_kept_mouse(function(hand, device)
    hand.flick(-60)
    hand.move(UNIT)
    T.near(hand.paddle.z, 1, CLOSE)
    device.kept = false
    hand.rest(5)
    T.near(hand.paddle.z, 1, CLOSE, "let go")
    device.kept = true
    hand.rest(5)
    T.near(hand.paddle.z, 1, CLOSE, "taken again")
    device.kept = false
    hand.move(UNIT)
    hand.move(UNIT)
    T.near(hand.paddle.z, (device.y - MIDDLE_Y) / UNIT, CLOSE, "free, it goes to the pointer")
  end)
end

return tests
