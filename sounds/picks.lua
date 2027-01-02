-- Which version of each Sound effect the game plays, as the author picked them by ear (#15, and #43 for
-- the Pick-ups'). The soundboard starts from these too. To change a pick, put another version's name: they're listed in
-- effects.lua, and the soundboard plays them.

return {
  plain_return = "knock",
  smash = "racket",
  block = "cushion",
  side_touch = "tock",
  wall_bounce = "board",
  twist = "strings",
  swing = "zip",
  stagger = "buzz",
  serve = "toss",
  miss = "buzzer",
  rally_won = "horn",
  ace = "climb",
  points = "coin",
  pickup_appeared = "twinkle",
  pickup_collected = "power",
  shield_save = "glass",
  catch = "latch",
  opening = "beep",
  match_end = "anthem",
  achievement_unlocked = "rough", -- the only one for now: #55 makes three to pick from
  menu_move = "blip",
  menu_confirm = "blip",
  menu_back = "blip",
}
