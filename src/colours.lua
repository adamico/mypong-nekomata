-- The game's palette (ADR-0009): the slot of each colour in palette.png. tools/make_palette.py
-- writes palette.png from the hex codes here, so run it after changing one.
--
-- The first ten are the Omarchy version's own; the rest are shades for a flat Court.

return {
  BLACK = 1, -- #000000
  WHITE = 2, -- #ffffff
  GREY = 3, -- #7a7a7a
  RED = 4, -- #c46c71
  GREEN = 5, -- #56ac4d
  YELLOW = 6, -- #edf171
  BLUE = 7, -- #706deb
  MAGENTA = 8, -- #a24eab
  CYAN = 9, -- #75cec8
  ORANGE = 10, -- #d0783c
  FLOOR = 11, -- #15151c
  SHADOW = 12, -- #050508
  WALL = 13, -- #b3b3bc
  WALL_DARK = 14, -- #55555f
  CYAN_DARK = 15, -- #2f6a72
  ORANGE_DARK = 16, -- #7a3d24
}
