-- The starfield everything floats over: stars that drift and twinkle, the brighter ones nearer and
-- faster. They shine around the Court and show only faintly through its floor.

local Colours = require("src.colours")
local Random = require("src.random")
local View = require("src.view")

local Starfield = {}

local COUNT, SEED = 260, 14
local SLOWEST, FASTEST = 1.5, 7 -- pixels a second
local FAINTEST = 0.2
local LARGE_FROM = 0.75 -- the brightness from which a star is two pixels wide
local TINTED = 0.3 -- how many of the stars have a colour
local TINTS = { Colours.BLUE, Colours.YELLOW, Colours.CYAN, Colours.ORANGE, Colours.RED }
local THROUGH_FLOOR = 0.12 -- how much of a star the Court's floor lets through

local STARS = {}
do
  local random = Random.new(SEED)
  for i = 1, COUNT do
    local near = random() ^ 3 -- most are far away
    STARS[i] = {
      x = random() * View.WIDTH, y = math.floor(random() * View.HEIGHT),
      speed = util.lerp(SLOWEST, FASTEST, near), brightness = util.lerp(FAINTEST, 1, near),
      colour = random() < TINTED and TINTS[math.floor(random() * #TINTS) + 1] or Colours.WHITE,
      twinkle = 0.8 + random() * 3, phase = random() * math.pi * 2,
    }
  end
end

local function is_on_court(x, y)
  local court = View.COURT
  return x >= court.x and x < court.x + court.w and y >= court.y and y < court.y + court.h
end

-- `time` is how long the game has run.
function Starfield.draw(time)
  for _, star in ipairs(STARS) do
    local x = math.floor((star.x + star.speed * time) % View.WIDTH)
    local alpha = star.brightness * (0.75 + 0.25 * math.sin(time * star.twinkle + star.phase))
    if is_on_court(x, star.y) then alpha = alpha * THROUGH_FLOOR end
    local size = star.brightness >= LARGE_FROM and 2 or 1
    gfx.rect_fill(x, star.y, size, size, star.colour, alpha)
  end
end

return Starfield
