-- What the Playground shows of its own: the Ball's speed, with a mark each time it changes, who plays
-- each side, and its controls. Its state is the table from `PlaygroundHud.new`, kept in `State`.

local Colours = require("src.colours")
local Controls = require("src.controls")
local CpuLabel = require("src.cpu_label")
local Prompt = require("src.prompt")
local Rally = require("src.rally")
local Text = require("src.text")
local View = require("src.view")

local PlaygroundHud = {}

local SPEED_Z, DETAIL_Z, STAGGER_Z = -7.6, -6, -5
local MARK_X, MARK_TIME, MARK_RISE = 7, 1.2, 10 -- in Court units, seconds and pixels
local LEAST_CHANGE = 0.01
local MARGIN = 19 -- the middle of what's left beside an end Wall, in pixels
local WHO_Y = 128
local CONTROLS_Y = View.HEIGHT - 13
local WHO = { player = "player", cpu = "CPU", empty = "empty" }

---@class PlaygroundHud
---@field speed? number the Ball's across the Court, while it's in flight
---@field ball? Ball   the one it's of: the first in play
---@field mark? { by: number, left: number } how much it last changed by, and how long that still shows

---@return PlaygroundHud
function PlaygroundHud.new()
  return {}
end

-- One frame of `dt`. A Serve's launch and its end aren't changes, nor is a Catch until the Ball leaves, nor showing
-- another Ball's.
function PlaygroundHud.update(hud, session, dt)
  local ball = session.balls[1]
  local before = ball == hud.ball and hud.speed or nil
  local now = session.phase == "rally" and (ball.catch and before or math.abs(ball.vx)) or nil
  hud.speed, hud.ball = now, ball
  local mark = hud.mark
  if mark then
    mark.left = mark.left - dt
    if mark.left <= 0 then hud.mark = nil end
  end
  if before and now and math.abs(now - before) > LEAST_CHANGE then hud.mark = { by = now - before, left = MARK_TIME } end
end

-- Text down the middle of the Court, on a patch of floor, or the Net would run through it.
local function draw_on_net(text, z, colour, scale)
  local x, y = View.to_screen(0, z)
  local w, h = neko.measure_text(text, scale)
  gfx.rect_fill(x - w / 2 - 2, util.round(y - h / 2), w + 4, h, Colours.FLOOR)
  Text.centred(text, x, y, colour, scale)
end

-- The Ball's speed, where a Match has its Points: the pieces in play pass over it.
function PlaygroundHud.draw_on_floor(hud, session)
  local rally = session.rally
  draw_on_net(hud.speed and ("BALL %.1f"):format(hud.speed) or "BALL", SPEED_Z, Colours.WALL, 2)
  local detail = ("x%.2f a Serve's    Speed steps: %g"):format((hud.speed or rally.speed) / Rally.SERVE_DX, rally.steps)
  draw_on_net(detail, DETAIL_Z, Colours.GREY, 1)
  if rally:smashes_stagger() then draw_on_net("Smashes Stagger", STAGGER_Z, Colours.ORANGE, 1) end
  local mark = hud.mark
  if not mark then return end
  local shown = mark.left / MARK_TIME
  local x, y = View.to_screen(MARK_X, SPEED_Z)
  local colour = mark.by > 0 and Colours.ORANGE or Colours.CYAN
  Text.centred(("%+.1f"):format(mark.by), x, y - (1 - shown) * MARK_RISE, colour, 2, math.min(1, shown * 3))
end

local function centred_prompt(items, x, y, colour)
  Prompt.draw(items, x - Prompt.width(items) / 2, y, colour)
end

-- Around the Court: who plays each side beside its end Wall, and the other controls below.
---@param cpu_level integer
---@param devices Devices
function PlaygroundHud.draw_around(session, cpu_level, devices)
  for player, control in ipairs({ "cyan_side", "orange_side" }) do
    local x = player == 1 and MARGIN or View.WIDTH - MARGIN
    centred_prompt({ Controls.prompt_or_key(devices, control) }, x, WHO_Y - 16)
    Text.centred(WHO[session.sides[player]], x, WHO_Y + 6, View.PADDLE_COLOURS[player])
  end
  gfx.rect_fill(0, CONTROLS_Y - 1, View.WIDTH, View.HEIGHT - CONTROLS_Y + 1, Colours.BLACK)
  centred_prompt({
    Controls.prompt_or_key(devices, "serve_again"), "serve again ", Controls.prompt_or_key(devices, "speed"), "speed ",
    Controls.prompt_or_key(devices, "cpu_level"), "CPU: " .. CpuLabel.name(cpu_level) .. " ",
    Controls.prompt_or_key(devices, "pickup"), "Pick-up ", Controls.prompt_or_key(devices, "hitboxes"), "hitboxes ", Controls.prompt_or_key(devices, "title"), "title",
  }, View.WIDTH / 2, CONTROLS_Y, Colours.WALL)
end

return PlaygroundHud
