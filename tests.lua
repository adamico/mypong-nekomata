-- Every test, run inside the engine without a window or sound:
--
--   ./run_tests.sh
--
-- A test file in tests/ returns a table of tests by name. List it here. While the
-- tests of `RULES` run, the engine's drawing, sound and input are out of reach, so
-- a rule that calls them fails.
--
-- run_tests.sh runs the tests in several engines at once: TESTS_PART="2/4" is the second of four, which takes every
-- fourth test. Without it, all of them run.

local RULES = {
  "achievement_rules",
  "achievements_long_rally",
  "achievements_match",
  "achievements_rally_won",
  "activity",
  "adaptive",
  "attract",
  "clock",
  "court",
  "cpu",
  "cpu_plan",
  "cpu_sides",
  "devices",
  "flick",
  "match",
  "opening",
  "paddle",
  "playground",
  "random",
  "rally",
  "recorded_matches",
  "session",
  "session_balls",
  "session_long_paddle",
  "session_magnet",
  "session_pickups",
  "session_playground",
  "session_split",
  "session_two_balls_held",
  "stroke",
  "title_menu",
}
local GAME = {
  "achievement_book",
  "achievement_popup",
  "achievements_screen",
  "attract_scene",
  "impact",
  "match_end",
  "mouse",
  "controls",
  "backdrop",
  "feedback",
  "growth",
  "help_pages",
  "hitboxes",
  "leaderboard",
  "music",
  "online",
  "pause_menu",
  "pickup_view",
  "save_clearing",
  "saved",
  "soft_shapes",
  "sound_effects",
}

local OUT_OF_BOUNDS = { "gfx", "input", "synth", "song", "music", "effect", "net", "neko" }

local function trap(name)
  return setmetatable({}, {
    __index = function(_, field) error(("the rules used %s.%s"):format(name, field), 2) end,
  })
end

local function without_engine(run)
  local real = {}
  for _, name in ipairs(OUT_OF_BOUNDS) do real[name], _G[name] = _G[name], trap(name) end
  local ok, message = pcall(run)
  for name, original in pairs(real) do _G[name] = original end
  if not ok then error(message, 0) end
end

local function collect()
  local all = {}
  local function add(files, runner)
    for _, file in ipairs(files) do
      local names, tests = {}, require("tests." .. file)
      for name in pairs(tests) do table.insert(names, name) end
      table.sort(names)
      for _, name in ipairs(names) do
        table.insert(all, { name = file .. ": " .. name, run = function() runner(tests[name]) end })
      end
    end
  end
  add(RULES, without_engine)
  add(GAME, function(run) run() end)
  return all
end

local function part_of(all)
  local part, parts = (os.getenv("TESTS_PART") or "1/1"):match("^(%d+)/(%d+)$")
  local mine = {}
  for i = tonumber(part), #all, tonumber(parts) do table.insert(mine, all[i]) end
  return mine
end

-- `nekomata check` stops any callback that takes 10 seconds, so the tests are
-- spread over the frames it runs.
local FRAMES = 40

function _init()
  State = { tests = part_of(collect()), done = 0, failed = 0 }
end

function _update()
  for _ = 1, math.ceil(#State.tests / FRAMES) do
    local test = State.tests[State.done + 1]
    if not test then
      if State.failed > 0 then error(("%d of %d tests FAILED"):format(State.failed, State.done), 0) end
      print(("TESTS OK: %d passed"):format(State.done))
      neko.quit()
      return
    end
    State.done = State.done + 1
    local ok, message = pcall(test.run)
    if not ok then
      State.failed = State.failed + 1
      print("FAILED " .. test.name .. "\n  " .. tostring(message))
    end
  end
end
