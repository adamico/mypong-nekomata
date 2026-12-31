-- Reads the mouse for src/controls.lua: whoever has it steers by moving it and Fires with the
-- button (ADR-0014). Its flicks are read in src/flick.lua.

local JsMath = require("src.js_math")
local Measures = require("src.measures")
local View = require("src.view")

---@class Mouse
---@field player integer who has it, 0 for no one
---@field steers boolean while the pointer is free: it moved since a movement key was last held
---@field plays boolean  it was read since the last frame drawn
---@field x? integer     where the pointer was
---@field y? integer
---@field held boolean   the pointer was kept inside the game
---@field aim? number    where its Paddle is to go, in Court units
local Mouse = {}
Mouse.__index = Mouse

-- For a new Session: it steers once it moves.
function Mouse.new(player)
  return setmetatable({ player = player, steers = false, plays = false, held = false }, Mouse)
end

local function has_player(mouse, sides)
  return sides[mouse.player] == "player"
end

-- Where the mouse sends `paddle` while the pointer is held: on from its last aim, by the `dy` pixels it
-- moved. It can't be the pointer's place, which stops at the sides of the screen. In a Stroke or a
-- Stagger the aim stays with the Paddle, so the Paddle doesn't jump after.
---@param aim number? the last frame's, nil to start from the Paddle
---@param paddle Paddle
---@param dy number
---@return number
local function follow(aim, paddle, dy)
  if not paddle.stroke:is_upright() then return paddle.z end
  return JsMath.clamp((aim or paddle.z) + View.to_court_length(dy), -Measures.PADDLE_MAX_Z, Measures.PADDLE_MAX_Z)
end

-- Adds the mouse to the inputs read from the other devices. A direction there takes over from it
-- until it moves again.
---@param inputs Paddle.Input[]
---@param sides Session.Side[]
---@param paddles Paddle[]
function Mouse:add_to(inputs, sides, paddles)
  if not has_player(self, sides) then return end
  self.plays = true
  local x, y = input.mouse()
  local held = input.mouse_grabbed()
  if self.x and (x ~= self.x or y ~= self.y) then self.steers = true end
  if held ~= self.held then self.steers, self.aim = false, nil end
  self.x, self.y, self.held = x, y, held
  local mine = inputs[self.player]
  mine.fire = mine.fire or input.mouse_held(input.MOUSE_LEFT)
  if mine.dir ~= 0 then
    self.steers, self.aim = false, nil
  elseif held then
    self.aim = follow(self.aim, paddles[self.player], select(2, input.mouse_delta()))
  elseif self.steers then
    self.aim = select(2, View.to_court(x, y))
  end
  mine.aim = self.aim
end

---@param sides Session.Side[]
function Mouse:fire_pressed(sides)
  return has_player(self, sides) and input.mouse_pressed(input.MOUSE_LEFT)
end

-- Did anyone just click a button or turn the wheel?
function Mouse.used()
  for _, button in ipairs({ input.MOUSE_LEFT, input.MOUSE_RIGHT, input.MOUSE_MIDDLE }) do
    if input.mouse_pressed(button) then return true end
  end
  return input.mouse_scroll() ~= 0
end

-- Once a frame, after the scenes: the pointer stays inside the game while the mouse plays (ADR-0014). Nekomata
-- lets go of it by itself while paused, when nothing calls this.
---@param mouse Mouse? nil before the first Session
function Mouse.keep_inside(mouse)
  input.set_mouse_grabbed(mouse ~= nil and mouse.plays)
end

-- Once a frame drawn: the cursor hides while the mouse plays. Nekomata's pause menu stops the
-- updates but not the drawing, so it shows there too.
---@param mouse Mouse? nil before the first Session
function Mouse.show_cursor(mouse)
  local visible = not (mouse and mouse.plays)
  if mouse then mouse.plays = false end
  if input.mouse_visible() ~= visible then input.set_mouse_visible(visible) end
end

return Mouse
