-- A short made-up Match for the soundboard, to hear the chosen Sound effects together: an Opening,
-- a Rally that two hard Smashes speed up until one Staggers, a Miss, an Ace, then the menus. Each cue has
-- when it plays, in seconds, the Sound effect and its options. Later cues come later.

local CYAN, ORANGE = -0.88, 0.88 -- where the Paddles are

return {
  { at = 0.0, effect = "opening", arrival = 1, pan = 0 },
  { at = 0.4, effect = "opening", arrival = 2, pan = 0 },
  { at = 0.8, effect = "opening", arrival = 3, pan = 0 },

  { at = 1.7, effect = "serve", pan = 0 },
  { at = 2.7, effect = "plain_return", speed_steps = 0, pan = ORANGE },
  { at = 3.4, effect = "wall_bounce", pan = 0.1 },
  { at = 3.9, effect = "twist", wind_up = 1, pan = CYAN },
  { at = 3.98, effect = "twist", wind_up = 2, pan = CYAN },
  { at = 4.06, effect = "twist", wind_up = 3, pan = CYAN },
  { at = 4.4, effect = "swing", pan = CYAN },
  { at = 4.44, effect = "smash", wind_up = 3, pan = CYAN },
  { at = 5.3, effect = "plain_return", speed_steps = 1.5, pan = ORANGE },
  { at = 5.7, effect = "wall_bounce", pan = 0.2 },
  { at = 5.9, effect = "twist", wind_up = 1, pan = CYAN },
  { at = 5.98, effect = "twist", wind_up = 2, pan = CYAN },
  { at = 6.06, effect = "twist", wind_up = 3, pan = CYAN },
  { at = 6.2, effect = "swing", pan = CYAN },
  { at = 6.24, effect = "smash", wind_up = 3, pan = CYAN },
  { at = 6.9, effect = "side_touch", pan = ORANGE },
  { at = 6.9, effect = "stagger", pan = ORANGE },
  { at = 7.6, effect = "plain_return", speed_steps = 3, pan = CYAN },
  { at = 7.9, effect = "twist", wind_up = 1, pan = ORANGE },
  { at = 7.98, effect = "twist", wind_up = 2, pan = ORANGE },
  { at = 8.2, effect = "swing", pan = ORANGE },
  { at = 8.24, effect = "smash", wind_up = 2, pan = ORANGE },
  { at = 8.5, effect = "twist", wind_up = 1, pan = CYAN },
  { at = 8.75, effect = "swing", pan = CYAN },
  { at = 8.79, effect = "block", pan = CYAN },
  { at = 9.7, effect = "plain_return", speed_steps = 4, pan = ORANGE },
  { at = 10.3, effect = "plain_return", speed_steps = 4, pan = CYAN },
  { at = 10.6, effect = "wall_bounce", pan = 0.3 },
  { at = 10.95, effect = "miss", pan = 1 },
  { at = 11.5, effect = "points", pan = -0.4 },
  { at = 11.65, effect = "points", pan = 0.4 },

  { at = 12.6, effect = "serve", pan = 0 },
  { at = 13.6, effect = "ace", pan = 1 },
  { at = 14.1, effect = "points", pan = -0.4 },
  { at = 15.0, effect = "rally_won", pan = 1 },
  { at = 16.0, effect = "match_end", pan = 0 },

  { at = 18.5, effect = "menu_back", pan = 0 },
  { at = 19.2, effect = "menu_move", pan = 0 },
  { at = 19.4, effect = "menu_move", pan = 0 },
  { at = 19.8, effect = "menu_confirm", pan = 0 },
}
