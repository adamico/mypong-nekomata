-- What the players read during a Session: the Points and the Rally length on the Court's floor,
-- the Serves left on the top Wall, and a tag beside each Paddle at the start and as it changes hands.
-- The Playground has no Points and no Serves left; src/playground_hud.lua has what's its own. Its state is the
-- `hud` table from `Hud.new`, kept in `State`.

local Colours = require("src.colours")
local Match = require("src.match")
local Measures = require("src.measures")
local Opening = require("src.opening")
local Text = require("src.text")
local View = require("src.view")

local Hud = {}

local POINTS_X, POINTS_Z, POINTS_SCALE = 4.6, -7, 3
local RALLY_Z, RALLY_SCALE = 8.2, 2
local SERVE_GAP, SERVE_R = 0.9, 3 -- between two Serves left in Court units, and each in pixels
local TAG_X = Measures.PADDLE_X - 2.2
local TAG_HOLD, TAG_FADE = 1.4, 0.9 -- seconds
local TAG_RISE = 8 -- pixels a second, as it fades

local DARK = { Colours.CYAN_DARK, Colours.ORANGE_DARK }

function Hud.new()
  return { tag_ages = { 0, 0 }, tags = {} }
end

function Hud.update(hud, session, dt)
  if not session.opening:paddles_are_in() then return end
  for player, who in ipairs(session.sides) do
    if hud.tags[player] ~= who then hud.tags[player], hud.tag_ages[player] = who, 0 end
    hud.tag_ages[player] = hud.tag_ages[player] + dt
  end
end

-- Drawn before the pieces in play, which pass over it.
function Hud.draw_on_floor(session)
  for player, points in ipairs(session.match and session.match:points() or {}) do
    local x, y = View.to_screen(session.paddles[player].side * POINTS_X, POINTS_Z)
    Text.centred(points, x, y, DARK[player], POINTS_SCALE)
  end
  if session.rally.length > 0 then
    local x, y = View.to_screen(0, RALLY_Z)
    local w, h = neko.measure_text(tostring(session.rally.length), RALLY_SCALE)
    gfx.rect_fill(x - w / 2 - 2, y - h / 2, w + 4, h, Colours.FLOOR) -- the Net would run through it
    Text.centred(session.rally.length, x, y, Colours.WALL, RALLY_SCALE)
  end
end

-- Those left are lit and those used up are dark. In the Opening each pops up in its turn.
local function draw_serves_left(session)
  if not session.match then return end
  for n = 1, Match.SERVES do
    local x, y = View.to_screen((n - (Match.SERVES + 1) / 2) * SERVE_GAP, -Measures.HALF_H)
    y = y - View.WALL_H + SERVE_R + 1
    gfx.circ_fill(x, y, SERVE_R + 1, Colours.WALL_DARK)
    local size = View.pop(session.opening:since_serve(n), Opening.SERVE_POP)
    if n <= session.match.serves_left and size > 0 then gfx.circ_fill(x, y, SERVE_R * size, Colours.YELLOW) end
  end
end

-- Each tag follows its Paddle, then fades.
local function draw_tags(hud, session, blend)
  for player, paddle in ipairs(session.paddles) do
    local age, who = hud.tag_ages[player], session.sides[player]
    local faded = math.max(0, age - TAG_HOLD)
    if age == 0 or faded >= TAG_FADE or who == "empty" then goto continue end
    local x, y = View.to_screen(paddle.side * TAG_X, util.lerp(paddle.prev_z, paddle.z, blend))
    local tag = who == "cpu" and "CPU" or "P" .. player
    Text.centred(tag, x, y - faded * TAG_RISE, View.PADDLE_COLOURS[player], 2, 1 - faded / TAG_FADE)
    ::continue::
  end
end

-- Drawn over everything on the Court.
function Hud.draw_over(hud, session, blend)
  draw_serves_left(session)
  draw_tags(hud, session, blend)
end

return Hud
