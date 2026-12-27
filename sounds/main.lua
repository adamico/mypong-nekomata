-- The soundboard: plays the versions of each Sound effect, to choose between them by ear. It's a
-- Nekomata project of its own inside the game's: run it with `nekomata dev sounds`.

local Board = require("board")
local BoardView = require("board_view")

-- What each key does. Enter, P and Escape open Nekomata's pause menu.
local KEYS = {
  { input.KEY_UP, function(board) board:move_row(-1) end },
  { input.KEY_DOWN, function(board) board:move_row(1) end },
  { input.KEY_LEFT, function(board) board:move_version(-1) end },
  { input.KEY_RIGHT, function(board) board:move_version(1) end },
  { input.KEY_SPACE, function(board) board:play() end },
  { input.KEY_1, function(board) board:set_pan(-1) end },
  { input.KEY_2, function(board) board:set_pan(0) end },
  { input.KEY_3, function(board) board:set_pan(1) end },
  { input.KEY_S, function(board) board:next_step() end },
  { input.KEY_T, function(board) board:play_steps() end },
  { input.KEY_R, function(board) board:toggle_rally() end },
}

function _config()
  ---@type Nekomata.Config
  return {
    name = "mypong soundboard",
    game_id = "com.kc00l.mypong_soundboard",
    game_width = BoardView.WIDTH,
    game_height = BoardView.HEIGHT,
  }
end

function _init()
  State = { board = Board.new() }
end

function _update(dt)
  local board = State.board
  for _, key in ipairs(KEYS) do
    if input.key_pressed(key[1]) then key[2](board) end
  end
  local button = input.mouse_pressed(input.MOUSE_LEFT) and BoardView.hovered(board)
  if button then button.press(board) end
  board:update(dt)
end

function _draw()
  BoardView.draw(State.board)
end
