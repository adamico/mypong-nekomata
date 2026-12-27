-- The title screen: which kind of play, the CPU level and the Highscore.

local Backdrop = require("src.backdrop")
local Colours = require("src.colours")
local Controls = require("src.controls")
local CpuLevels = require("src.cpu_levels")
local Saved = require("src.saved")
local Text = require("src.text")
local View = require("src.view")

local Title = {}

-- The `State.setup` of each kind of play.
local SETUPS = {
  one_player = { kind = "match", sides = { "player", "cpu" } },
  two_players = { kind = "match", sides = { "player", "player" } },
}

local X = View.WIDTH / 2
local KEY_X, WORDS_X = X - 92, X - 72

function Title.enter(state)
  state.backdrop = Backdrop.new()
end

local function next_cpu_level(saved)
  saved.cpu_level = saved.cpu_level % #CpuLevels + 1
  Saved.store(saved)
end

function Title.update(state)
  local choice = Controls.chosen()
  if choice == "cpu_level" then next_cpu_level(state.saved) end
  if SETUPS[choice] then
    state.setup = SETUPS[choice]
    return "play"
  end
end

local function draw_choice(key, words, y)
  gfx.text(key, KEY_X, y, Colours.YELLOW)
  gfx.text(words, WORDS_X, y, Colours.WHITE)
end

function Title.draw(state)
  local saved = state.saved
  Backdrop.draw(state.backdrop, state.time)
  Text.centred("MYPONG", X, 60, Colours.CYAN, 5)
  if saved.highscore > 0 then Text.centred("Highscore " .. saved.highscore, X, 96, Colours.YELLOW) end
  draw_choice("1", "One player, against the CPU", 122)
  draw_choice("2", "Two players on one keyboard", 138)
  draw_choice("D", "CPU level: " .. CpuLevels[saved.cpu_level].name, 154)
  Text.centred("One player: W S or the arrows, Fire with Space or Shift", X, 192, Colours.GREY)
  Text.centred("Hold Fire with a direction to Twist, let go to Swing", X, 206, Colours.GREY)
end

return Title
