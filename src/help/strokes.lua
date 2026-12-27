-- The help's page on the Stroke, with a picture of a Twist, a Smash and a Block.

local Colours = require("src.colours")
local Controls = require("src.controls")
local Paddle = require("src.paddle")
local Prompt = require("src.prompt")
local Stroke = require("src.stroke")
local Text = require("src.text")
local View = require("src.view")

local PADDLE_X, PADDLE_Y = -16, 32 -- in a picture, from its middle and its top
local CAPTION_Y = 70
local BALL_R = 5
local CYAN, DOWN = 1, 1

-- How cyan's Paddle is turned this many steps into a Twist down.
local function turned(steps)
  return -Paddle.twist_angle(steps)
end

local function draw_twist(x, y, devices)
  local at_x, at_y = x + PADDLE_X, y + PADDLE_Y
  View.draw_turned_paddle(CYAN, DOWN, at_x, at_y, turned(Stroke.MAX_WIND))
  Prompt.draw({ Controls.prompt(devices, "fire") }, at_x + 18, at_y - 14)
  Prompt.draw({ "+", { "down" } }, at_x + 18, at_y + 1)
end

-- A Ball just off a half of the Paddle, `half` 1 for the Backward one, leaving square to the face.
local function draw_return(x, y, half, look, reach, colour, time)
  local at_x, at_y, rot = x + PADDLE_X, y + PADDLE_Y, turned(1)
  local across_x, across_y = math.cos(rot), -math.sin(rot)
  local from_x = at_x + math.sin(rot) * 14 * half + across_x * 11
  local from_y = at_y + math.cos(rot) * 14 * half + across_y * 11
  View.draw_turned_paddle(CYAN, DOWN, at_x, at_y, rot)
  for i = 0, 5 do
    local part = i / 6
    gfx.circ_fill(from_x + across_x * reach * part, from_y + across_y * reach * part, 1 + part * 3, colour, 0.15 + part * 0.5)
  end
  View.draw_ball_at(from_x + across_x * reach, from_y + across_y * reach, BALL_R, look, time)
end

local function draw_pictures(y, time, devices)
  local middle = View.WIDTH / 2
  draw_twist(middle - 112, y, devices)
  draw_return(middle, y, 1, "smashed", 40, Colours.ORANGE, time)
  draw_return(middle + 112, y, -1, "blocked", 22, Colours.GREY, time)
  for i, caption in ipairs({ "TWIST", "SMASH", "BLOCK" }) do
    Text.centred(caption, middle + (i - 2) * 112, y + CAPTION_Y, Colours.YELLOW)
  end
end

return {
  title = "STROKES",
  { picture = draw_pictures, height = 84 },
  { words = "Hold Fire with up or down to Twist, let go to Swing." },
  { words = "The lit half Smashes: the Rally speeds up for good," },
  { words = "by more the longer you wound up. A fast enough" },
  { words = "Smash Staggers whoever can't Smash or Block it." },
  { words = "The dark half Blocks: the Ball leaves slowly." },
}
