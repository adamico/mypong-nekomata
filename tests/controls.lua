local Controls = require("src.controls")
local Devices = require("src.devices")
local Mouse = require("src.mouse")
local T = require("tests.support")

local tests = {}

local PAD = 2 -- a gamepad's player number

-- Runs `play(device)` with a stand-in for Nekomata's input: `device` has the `keys` and the gamepad's
-- `buttons` that are down and were just pressed, and the pointer's `y`. The gamepad joins with `pad`.
local function with_devices(play)
  local real = input
  local device = { keys = {}, buttons = {}, y = 100, clicked = false, pad = false }
  local function key(code) return device.keys[code] or false end
  local function button(action, number) return number == PAD and device.buttons[action] or false end
  input = setmetatable({
    key_held = key, key_pressed = key, held = button, pressed = button,
    last_source = function(number) return device.pad and number == PAD and real.SOURCE_GAMEPAD or real.SOURCE_KEYBOARD end,
    mapping_for = function() return nil end,
    mouse = function() return 100, device.y end,
    mouse_held = function() return device.clicked end,
    mouse_pressed = function() return device.clicked end,
  }, { __index = real })
  local state = { devices = Devices.new() }
  function device.frame() Controls.update(state) end
  local ok, message = pcall(play, device)
  input = real
  Controls.update({ devices = Devices.new() })
  if not ok then error(message, 0) end
end

tests["X and a gamepad's back button both leave the Playground"] = function()
  with_devices(function(device)
    T.same_list(Controls.playground(), {})
    device.keys = { [input.KEY_X] = true }
    T.same_list(Controls.playground(), { "title" })
    device.keys, device.pad, device.buttons = {}, true, { [input.BTN2] = true }
    device.frame()
    T.same_list(Controls.playground(), { "title" })
  end)
end

tests["the Playground's controls keep their keys on screen while a gamepad is in use"] = function()
  with_devices(function(device)
    device.pad, device.buttons = true, { [input.BTN1] = true }
    device.frame()
    T.equal(Controls.prompt("serve_again"), nil, "on the gamepad")
    T.same_list(Controls.prompt_or_key("serve_again"), { "R" })
    T.same_list(Controls.prompt_or_key("title"), { "B" })
  end)
end

-- Who moves down with the key or the button now held: "cyan", "orange", "both" or "no one".
local function moved(sides, mouse)
  local inputs = Controls.read(sides, mouse)
  local cyan, orange = inputs[T.CYAN].dir == 1, inputs[T.ORANGE].dir == 1
  return cyan and orange and "both" or cyan and "cyan" or orange and "orange" or "no one"
end

tests["a side that changes hands in the Playground changes who the keys and the gamepad play"] = function()
  with_devices(function(device)
    device.pad, device.buttons = true, { [input.BTN1] = true }
    device.frame() -- the gamepad takes orange
    local mouse, sides = Mouse.new(0), { "player", "cpu" }
    local function expect(cyan, orange, by_w, by_arrow, by_gamepad)
      sides[1], sides[2] = cyan, orange
      local case = cyan .. " and " .. orange
      device.buttons, device.keys = {}, { [input.KEY_S] = true }
      T.equal(moved(sides, mouse), by_w, "S with " .. case)
      device.keys = { [input.KEY_DOWN] = true }
      T.equal(moved(sides, mouse), by_arrow, "down with " .. case)
      device.keys, device.buttons = {}, { [input.DOWN] = true }
      T.equal(moved(sides, mouse), by_gamepad, "the gamepad with " .. case)
    end
    expect("player", "cpu", "cyan", "cyan", "cyan")
    expect("player", "empty", "cyan", "cyan", "cyan")
    expect("player", "player", "cyan", "no one", "orange")
    expect("cpu", "player", "orange", "orange", "orange")
    expect("empty", "player", "orange", "orange", "orange")
    expect("empty", "cpu", "no one", "no one", "no one")
  end)
end

tests["the mouse stays its player's as the Playground's sides change hands"] = function()
  with_devices(function(device)
    local mouse, sides = Mouse.new(2), { "player", "empty" }
    device.clicked = true
    local function fires(player) return Controls.read(sides, mouse)[player].fire end
    T.equal(fires(T.CYAN), false)
    T.equal(fires(T.ORANGE), false, "with no one there")
    sides[2] = "player"
    T.equal(fires(T.ORANGE), true)
    sides[1] = "cpu"
    T.equal(fires(T.ORANGE), true, "alone")
    T.equal(fires(T.CYAN), false)
  end)
end

return tests
