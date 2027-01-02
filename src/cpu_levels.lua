-- The fixed CPU levels, from the weakest to the strongest. Each is at least as good as the one
-- before at every number:
--
--   hustle    its share of the top speed moving to its spot; a drive into the Ball is always flat out
--   react     seconds before it moves for a Ball
--   misread   how far off its read of the Ball's arrival can be, early on
--   foresee   the chance it reads the Wall bounces ahead
--   tight     how close to its spot it settles
--   smash, place, ricochet
--             each Shot's chance, else a Plain Return
--   counter   the chance it Smashes a Ball that would Stagger it; this and the Shots' chances
--             together are held to 0.95 (src/cpu_plan.lua)
--   aim       the chance a Placed shot is the best it could play: hardest to reach, or through the Pick-up (src/cpu_aim.lua).
--             The same for where it lets go of a Catch
--   recover   the chance it heads back to the middle between Returns

---@class CpuLevel
---@field name string
---@field hustle number
---@field react number
---@field misread number
---@field foresee number
---@field tight number
---@field smash number
---@field place number
---@field ricochet number
---@field counter number
---@field aim number
---@field recover number

---@type CpuLevel[]
return {
  {
    name = "ROOKIE", hustle = 0.55, react = 0.3, misread = 1.6, foresee = 0, tight = 0.6,
    smash = 0.12, place = 0, ricochet = 0, counter = 0.2, aim = 0, recover = 0,
  },
  {
    name = "CLUB", hustle = 0.8, react = 0.2, misread = 0.9, foresee = 0.6, tight = 0.35,
    smash = 0.25, place = 0.25, ricochet = 0.05, counter = 0.5, aim = 0.3, recover = 0.3,
  },
  {
    name = "PRO", hustle = 0.95, react = 0.14, misread = 0.45, foresee = 1, tight = 0.2,
    smash = 0.3, place = 0.45, ricochet = 0.12, counter = 0.8, aim = 0.7, recover = 0.8,
  },
  {
    name = "CHAMPION", hustle = 1, react = 0.09, misread = 0.15, foresee = 1, tight = 0.15,
    smash = 0.32, place = 0.48, ricochet = 0.15, counter = 1, aim = 1, recover = 1,
  },
}
