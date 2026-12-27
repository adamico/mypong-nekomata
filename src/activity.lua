-- Is anyone there? What Attract mode waits on. It reads no device: src/controls.lua tells it each frame
-- what it saw. Its state is the table from `Activity.new`, kept in `State`.

local Activity = {}

---@class Activity
---@field touched boolean was anything pressed or moved this frame?
---@field x? integer     where the pointer was
---@field y? integer
---@field updated boolean since the last frame drawn
---@field paused? boolean since the last update

---@return Activity
function Activity.new()
  return { touched = false, updated = true }
end

-- One frame: whether anything was just `pressed`, on any device, and where the pointer is.
function Activity.update(activity, pressed, x, y)
  local moved = activity.x ~= nil and (x ~= activity.x or y ~= activity.y)
  activity.touched = pressed or moved or activity.paused == true
  activity.x, activity.y, activity.updated, activity.paused = x, y, true, false
end

-- Once a frame drawn. Nekomata's pause menu keeps its keys to itself, and stops the updates but not the
-- drawing: a frame drawn without one means someone paused.
function Activity.drawn(activity)
  if not activity.updated then activity.paused = true end
  activity.updated = false
end

return Activity
