-- What's behind the Net, the Points and the pieces in play: the starfield, the Court's floor and
-- the Backdrop. The Backdrop's state is the `backdrop` table from `Backdrop.new`, kept in `State`.
-- Its tiles are in images/backdrop.png, which tools/make_backdrop.py writes (ADR-0018).

local Colours = require("src.colours")
local Starfield = require("src.starfield")
local View = require("src.view")

local Backdrop = {}

Backdrop.FRAMES = 8 -- in each pattern

local TILE_W, TILE_H = 64, 32
local COLOURS = { Colours.BLUE, Colours.GREEN, Colours.MAGENTA, Colours.RED } -- each pattern's
local ALPHA = 0.2

local SLOW, MIDDLE, FAST = 1 / 0.32, 1 / 0.16, 1 / 0.08 -- frames a second
local MIDDLE_FROM, FAST_FROM = 1, 3 -- in Speed steps
local EASE, FADE_OUT = 2.5, 4 -- how fast it changes speed, and leaves the end screen
local FADE_IN = 1.2 -- how much of a new pattern comes in each second

---@class Backdrop
---@field pattern? integer the pattern showing, from the Session
---@field frame number     where it is in its frames, 0 to 8
---@field rate number      frames a second
---@field arrived number   how much of the pattern has come in, 0 to 1
---@field shown number     1, going to 0 on the end screen
---@field strength number  how strongly it shows, 0 to 1

---@return Backdrop
function Backdrop.new()
  return { frame = 0, rate = 0, arrived = 0, shown = 1, strength = 0 }
end

-- `value` on its way to `target`, the same whatever the frame rate.
local function ease(value, target, speed, dt)
  return util.lerp(target, value, math.exp(-speed * dt))
end

local function rate_for(session)
  if session.phase ~= "rally" then return 0 end
  local steps = session.rally.steps
  return steps >= FAST_FROM and FAST or steps >= MIDDLE_FROM and MIDDLE or SLOW
end

-- One frame of `dt`, during `session` and on its end screen. A Serve's new pattern starts still.
function Backdrop.update(backdrop, session, dt)
  if backdrop.pattern ~= session.backdrop_pattern then
    backdrop.pattern = session.backdrop_pattern
    backdrop.frame, backdrop.rate, backdrop.arrived = 0, 0, 0
  end
  backdrop.rate = ease(backdrop.rate, rate_for(session), EASE, dt)
  backdrop.frame = (backdrop.frame + backdrop.rate * dt) % Backdrop.FRAMES
  backdrop.arrived = math.min(1, backdrop.arrived + FADE_IN * dt)
  backdrop.shown = ease(backdrop.shown, session.finished and 0 or 1, FADE_OUT, dt)
  backdrop.strength = backdrop.shown * backdrop.arrived ^ 2
end

-- The pattern's tiles over the Court, laid out from its centre and cut off at its edges.
local function draw_tiles(backdrop)
  local court = View.COURT
  local centre_x, centre_y = View.to_screen(0, 0)
  local source_x = math.floor(backdrop.frame) * TILE_W
  local source_y = (backdrop.pattern - 1) * TILE_H
  local left = centre_x - math.ceil((centre_x - court.x) / TILE_W) * TILE_W
  local top = centre_y - math.ceil((centre_y - court.y) / TILE_H) * TILE_H
  for y = top, court.y + court.h - 1, TILE_H do
    local from_y, to_y = math.max(y, court.y), math.min(y + TILE_H, court.y + court.h)
    for x = left, court.x + court.w - 1, TILE_W do
      local from_x, to_x = math.max(x, court.x), math.min(x + TILE_W, court.x + court.w)
      local w, h = to_x - from_x, to_y - from_y
      gfx.img_sspr_ex("backdrop", source_x + from_x - x, source_y + from_y - y, w, h, from_x, from_y, w, h,
        false, false, 0, COLOURS[backdrop.pattern], ALPHA * backdrop.strength)
    end
  end
end

-- `time` is how long the game has run, for the starfield.
function Backdrop.draw(backdrop, time)
  gfx.clear(Colours.BLACK)
  local court = View.COURT
  gfx.rect_fill(court.x, court.y, court.w, court.h, Colours.FLOOR)
  Starfield.draw(time)
  if backdrop.pattern then draw_tiles(backdrop) end
end

return Backdrop
