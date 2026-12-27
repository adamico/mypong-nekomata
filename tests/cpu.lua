local Court = require("src.court")
local Cpu = require("src.cpu")
local CpuLevels = require("src.cpu_levels")
local CpuSides = require("src.cpu_sides")
local JsMath = require("src.js_math")
local Measures = require("src.measures")
local Paddle = require("src.paddle")
local Rally = require("src.rally")
local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local DT = T.DT
local CHAMPION = 4
local FACE_X = Measures.PADDLE_X - Measures.PADDLE_W / 2 - Measures.BALL_R -- the Ball's, against a face

local tests = {}

---@class Approach
---@field ball Session.Ball
---@field rally? Rally
---@field opponent_z? number

-- Plays one Ball at the right Paddle as the game does: the CPU opponent's input steps the Paddle, and
-- the Court steps the Ball against it, with the left Paddle standing out of play. Stops once the
-- Ball is back at the left Paddle's face, has left, or after 6 seconds. Returns the Paddle's Court events, the Ball's z
-- back at that face (nil if it never got there), and the Shot it played.
---@param approach Approach
local function play_approach(cpu, approach)
  local ball, rally = approach.ball, approach.rally or Rally.new()
  local me, opponent, court = Paddle.new(T.RIGHT), Paddle.new(T.LEFT), Court.new(rally)
  opponent.z = approach.opponent_z or 0
  local events, shot = {}, nil
  local back_at
  for _ = 1, 6 / DT do
    me:step(cpu:think({ ball = ball, me = me, opponent = opponent, rally = rally, in_rally = true }, DT), DT)
    shot = cpu.plan and cpu.plan.shot
    for _, event in ipairs(court:step(ball, { me }, DT)) do
      if event.type == "left" then return events, back_at, shot end
      if event.paddle == me then table.insert(events, event) end
    end
    if ball.vx < 0 and ball.x <= -FACE_X then
      back_at = ball.z
      break
    end
  end
  return events, back_at, shot
end

local function first_of(events, type)
  for _, event in ipairs(events) do
    if event.type == type then return event end
  end
end

-- A z on the Court folded back between the Walls, one bounce at most.
local function bounced(z)
  local edge = Measures.HALF_H - Measures.BALL_R
  if math.abs(z) <= edge then return z end
  return JsMath.sign(z) * 2 * edge - z
end

tests["a Placed shot sends the Ball further from its opponent than a Plain Return off the face's centre would"] = function()
  local placed = 0
  for seed = 1, 40 do
    local opponent_z = (seed % 5 - 2) * 2
    local cpu = Cpu.new({ level = CHAMPION, random = Random.new(seed) })
    local ball = { x = -4, z = opponent_z, vx = Rally.SERVE_DX, vz = 0 }
    local events, back_at, shot = play_approach(cpu, { ball = ball, opponent_z = opponent_z })
    if shot == "place" then
      placed = placed + 1
      local met = first_of(events, "return")
      T.equal(met.kind, "plain")
      -- The face's centre sends a Ball at a Serve's speed 1.25 along the Court for 7.5 across it.
      local plain = bounced(met.z + (met.x + FACE_X) / 7.5 * 1.25)
      T.ok(math.abs(back_at - opponent_z) > math.abs(plain - opponent_z), ("seed %d: %s, not %s"):format(seed, back_at, plain))
    end
  end
  T.ok(placed >= 5, "only " .. placed .. " Placed shots")
end

-- A Rally just Smashed past two full Speed steps by the left player: the Ball as it flies now
-- Staggers a Plain Return.
local function staggering_rally()
  local rally = Rally.new()
  rally:set_steps(3)
  rally:face_return({ player = T.CYAN, at = -0.5, swinging = true, face = -1, wound = 1 })
  T.ok(rally:staggers())
  return rally
end

-- How the right Paddle met a staggering Ball flying from `x`, at a CPU level: each Return's `kind`,
-- and the `shot` played.
local function met_staggering(level, x)
  local met = {}
  for seed = 1, 30 do
    local rally = staggering_rally()
    local cpu = Cpu.new({ level = level, random = Random.new(seed) })
    local ball = { x = x, z = (seed % 7 - 3) * 1.5, vx = rally.speed, vz = 0 }
    local events, _, shot = play_approach(cpu, { ball = ball, rally = rally })
    local hit = first_of(events, "return")
    if hit then table.insert(met, { kind = hit.kind, shot = shot }) end
  end
  return met
end

local function count_kind(met, kind)
  local count = 0
  for _, hit in ipairs(met) do
    if hit.kind == kind then count = count + 1 end
  end
  return count
end

tests["a Champion Smashes a Ball that would Stagger it back, and no CPU level plans a Block"] = function()
  T.ok(count_kind(met_staggering(CHAMPION, -8), "smash") >= 25, "too few Smashes")
  for level = 1, #CpuLevels do T.equal(count_kind(met_staggering(level, -8), "block"), 0, "Blocks") end
end

tests["a Smash it has no time to wind up becomes a Plain Return"] = function()
  local plain = 0
  for x = 4, 6 do
    local met = met_staggering(CHAMPION, x)
    plain = plain + count_kind(met, "plain")
    for _, hit in ipairs(met) do T.equal(hit.shot, hit.kind) end
  end
  T.ok(plain >= 10, "only " .. plain)
end

tests["a Ricochet touches the Ball with the Paddle's end, not its face"] = function()
  local ricochets = 0
  for seed = 1, 180 do
    local cpu = Cpu.new({ level = CHAMPION, random = Random.new(seed) })
    local ball = { x = -10, z = (seed % 9 - 4) * 1.5, vx = Rally.SERVE_DX, vz = (seed % 2 == 1 and 1 or -1) * 2.5 }
    local events, _, shot = play_approach(cpu, { ball = ball })
    if first_of(events, "side_touch") then
      ricochets = ricochets + 1
      T.equal(shot, "ricochet")
      T.equal(first_of(events, "return"), nil)
    end
  end
  T.ok(ricochets >= 12, "only " .. ricochets .. " Side touches")
end

-- A Session with the CPU on both sides, and its CpuSides.
local function cpu_match(level, seed)
  local sides, random = { "cpu", "cpu" }, Random.new(seed)
  return Session.new({ kind = "match", sides = sides, random = random }),
    CpuSides.new({ sides = sides, level = level, random = random })
end

local NOTHING = { { dir = 0, fire = false }, { dir = 0, fire = false } }

tests["it presses what a player could, and its Paddles keep to the keys' top speed and their pick-up"] = function()
  for level = 1, #CpuLevels do
    local session, cpu_sides = cpu_match(level, level)
    local top_speed, speeds = 0, { 0, 0 }
    for _ = 1, 60 / DT do
      local inputs = cpu_sides:inputs(session, NOTHING, DT)
      session:step(inputs, DT)
      for player, paddle in ipairs(session.paddles) do
        local input = inputs[player]
        T.ok(input.dir == -1 or input.dir == 0 or input.dir == 1, "a direction no key gives")
        T.ok(type(input.fire) == "boolean" and input.aim == nil, "an input no key gives")
        local moved = math.abs(paddle.z - paddle.prev_z)
        T.ok(moved <= 15 * DT + 1e-12, "faster than a key moves it")
        T.ok(math.abs(paddle.vz) <= speeds[player] + 190 * DT + 1e-9, "a quicker start than a key gives it")
        speeds[player] = math.abs(paddle.vz)
        top_speed = math.max(top_speed, math.abs(paddle.vz))
      end
    end
    T.ok(top_speed > 5, "it never moved")
  end
end

tests["it draws no random numbers while a Smash freezes play"] = function()
  local session, cpu_sides = cpu_match(CHAMPION, 1)
  local frozen = 0
  for _ = 1, 60 / DT do
    local inputs = cpu_sides:inputs(session, NOTHING, DT)
    if session.hitstop > 0 then
      frozen = frozen + 1
      T.equal(inputs, NOTHING, "the inputs in a hitstop")
    end
    session:step(inputs, DT)
  end
  T.ok(frozen > 0, "no Smash")
end

tests["a player's own side keeps their input"] = function()
  local sides, random = { "player", "cpu" }, Random.new(1)
  local session = Session.new({ kind = "match", sides = sides, random = random })
  local cpu_sides = CpuSides.new({ sides = sides, level = 1, random = random })
  local mine = { dir = -1, fire = true }
  local inputs = cpu_sides:inputs(session, { mine, NOTHING[2] }, DT)
  T.equal(inputs[T.CYAN], mine)
  T.ok(inputs[T.ORANGE] ~= NOTHING[2], "orange's comes from the CPU opponent")
end

tests["a Champion beats a Rookie"] = function()
  local wins = 0
  for seed = 1, 3 do
    local sides, random = { "cpu", "cpu" }, Random.new(seed)
    local session = Session.new({ kind = "match", sides = sides, random = random })
    local rookie = CpuSides.new({ sides = { "cpu", "player" }, level = 1, random = random })
    local champion = CpuSides.new({ sides = { "player", "cpu" }, level = CHAMPION, random = random })
    for _ = 1, 600 / DT do
      if session.finished then break end
      session:step(champion:inputs(session, rookie:inputs(session, NOTHING, DT), DT), DT)
    end
    T.ok(session.finished, "the Match never finished")
    if session.match.winner == T.ORANGE then wins = wins + 1 end
  end
  T.equal(wins, 3)
end

return tests
