-- How a CPU opponent plays each Shot and learns from it. What it plans is in tests/cpu_plan.lua, and who gets
-- one in tests/cpu_sides.lua.

local Adaptive = require("src.adaptive")
local Ball = require("src.ball")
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
---@field ball Ball
---@field rally? Rally
---@field opponent_z? number
---@field half_h? number half the right Paddle's length, a new one's unless given

-- Plays one Ball at the right Paddle as the game does: the CPU opponent's input steps the Paddle, and
-- the Court steps the Ball against it, with the left Paddle standing out of play. Stops once the
-- Ball is back at the left Paddle's face, has left, or after 6 seconds. Returns the Paddle's Court events, the Ball's z
-- back at that face (nil if it never got there), and the Shot it played.
---@param approach Approach
local function play_approach(cpu, approach)
  local ball, rally = approach.ball, approach.rally or Rally.new()
  local me, opponent, court = Paddle.new(T.RIGHT), Paddle.new(T.LEFT), Court.new(rally)
  opponent.z = approach.opponent_z or 0
  if approach.half_h then me:resize(approach.half_h) end
  local events, shot = {}, nil
  local back_at
  for _ = 1, 6 / DT do
    me:step(cpu:think({ balls = { ball }, me = me, opponent = opponent, rally = rally, in_rally = true }, DT), DT)
    shot = cpu.plan and cpu.plan.shot
    for _, event in ipairs(court:step(ball, { me }, DT)) do
      if event.type == "left" then return events, back_at, shot end
      if event.paddle == me then
        table.insert(events, event)
        cpu:touched(event)
      end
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
    local ball = Ball.new({ x = -4, z = opponent_z, vx = Rally.SERVE_DX, vz = 0 })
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

-- A Rally just Smashed past two full Speed steps by the left player, and its Ball, now flying straight from `x`, `z`:
-- it Staggers a Plain Return.
local function staggering_rally(x, z)
  local rally, ball = Rally.new(), Ball.new({ x = x, z = z })
  rally:set_steps(3)
  rally:face_return(ball, { player = T.CYAN, at = -0.5, swinging = true, face = -1, wound = 1 })
  ball.vx = rally.speed
  T.ok(Rally.staggers(ball))
  return rally, ball
end

-- How the right Paddle met a staggering Ball flying from `x`, at a CPU level: each Return's `kind`,
-- and the `shot` played.
local function met_staggering(level, x)
  local met = {}
  for seed = 1, 30 do
    local rally, ball = staggering_rally(x, (seed % 7 - 3) * 1.5)
    local cpu = Cpu.new({ level = level, random = Random.new(seed) })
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

-- Each read the Ball where it was, at the other Wall, and turned the wrong half to it. Every Plain Return then came off the same
-- segment, so a Match in Attract mode could go on for ever.
tests["two Rookies with Long Paddles don't send the Ball from corner to corner for ever"] = function()
  for seed = 1, 12 do
    local random = Random.new(seed)
    local session = Session.new({ kind = "match", sides = { "cpu", "cpu" }, random = random, pickups = false })
    local cpus = CpuSides.new({ kind = "match", sides = session.sides, level = 1, random = random })
    local still = { { dir = 0, fire = false }, { dir = 0, fire = false } }
    while session.phase ~= "rally" do session:step(still, DT) end
    for player, paddle in ipairs(session.paddles) do
      paddle:resize(3.15)
      paddle.z = player == T.CYAN and 5.9 or -5.9
    end
    session.rally.steps, session.rally.speed = 1.5, 13.125
    session.balls = { Ball.new({ x = -13.2, z = 8.4, vx = 13.125, vz = 10 }) }
    local steps = 0
    while session.phase == "rally" and session.rally.steps == 1.5 do
      steps = steps + 1
      T.ok(steps < 200 / DT, "no Smash and no Miss in 200 seconds, seed " .. seed)
      cpus:react(session:step(cpus:inputs(session, still, DT), DT))
    end
  end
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
  for _, half_h in ipairs({ 2.1, 3.15 }) do
    local ricochets = 0
    for seed = 1, 180 do
      local cpu = Cpu.new({ level = CHAMPION, random = Random.new(seed) })
      local ball = Ball.new({ x = -10, z = (seed % 9 - 4) * 1.5, vx = Rally.SERVE_DX, vz = (seed % 2 == 1 and 1 or -1) * 2.5 })
      local events, _, shot = play_approach(cpu, { ball = ball, half_h = half_h })
      if first_of(events, "side_touch") then
        ricochets = ricochets + 1
        T.equal(shot, "ricochet")
        T.equal(first_of(events, "return"), nil)
      end
    end
    T.ok(ricochets >= 12, ("only %d Side touches with a half of %s"):format(ricochets, half_h))
  end
end

-- One approach told through the interface: the Ball comes at the right Paddle, which touches it as
-- `touches` say, and goes back; then the Rally ends past the left Paddle.
local function told_approach(cpu, touches)
  local me, opponent, rally = Paddle.new(T.RIGHT), Paddle.new(T.LEFT), Rally.new()
  local ball = Ball.new({ x = 0, z = 0, vx = rally.speed, vz = 0 })
  local view = { balls = { ball }, me = me, opponent = opponent, rally = rally, in_rally = true }
  cpu:think(view, DT)
  for _, touch in ipairs(touches) do
    touch.ball = ball
    cpu:touched(touch)
  end
  ball.vx = -ball.vx
  cpu:think(view, DT)
  return cpu:rally_over(ball, false, false)
end

tests["with a Ball flying away and one coming, it plays the one coming, and counts where that one went"] = function()
  local me, opponent, rally = Paddle.new(T.RIGHT), Paddle.new(T.LEFT), Rally.new()
  local away, coming = Ball.new({ x = 0, z = -5, vx = -7.5 }), Ball.new({ x = 5, z = 6, vx = 7.5 })
  local adaptive = Adaptive.new()
  local cpu = Cpu.new({ adaptive = adaptive, learns = true, random = Random.new(1) })
  local view = { balls = { away, coming }, me = me, opponent = opponent, rally = rally, in_rally = true }
  cpu:think(view, DT)
  T.equal(cpu.plan.ball, coming)
  cpu:touched({ type = "return", kind = "plain", ball = coming })
  coming.vx = -7.5
  cpu:think(view, DT)
  cpu:rally_over(coming, false, false)
  T.equal(adaptive:kept().book.side.down.tries, 1)
  T.equal(adaptive:kept().book.side.up.tries, 0)
end

-- What a CPU opponent on the right is shown with these Balls in play.
local function view_of(...)
  return { balls = { ... }, me = Paddle.new(T.RIGHT), opponent = Paddle.new(T.LEFT), rally = Rally.new(), in_rally = true }
end

tests["with two Balls coming, it plans for the one that reaches its face first, wherever it is in the list"] = function()
  local near_but_slow, fast = Ball.new({ x = 4, vx = 3 }), Ball.new({ x = 0, vx = 15 })
  for _, view in ipairs({ view_of(near_but_slow, fast), view_of(fast, near_but_slow) }) do
    local cpu = Cpu.new({ level = CHAMPION, random = Random.new(1) })
    cpu:think(view, DT)
    T.equal(cpu.plan.ball, fast)
  end
end

tests["it plans again when another Ball comes to reach it first, and not before"] = function()
  local first, second = Ball.new({ x = 0, vx = 7.5 }), Ball.new({ x = 0, vx = -7.5 })
  local cpu, view = Cpu.new({ level = CHAMPION, random = Random.new(1) }), view_of(first, second)
  cpu:think(view, DT)
  local plan = cpu.plan
  second.vx = 7 -- it comes too, but later
  cpu:think(view, DT)
  T.equal(cpu.plan, plan)
  second.vx = 15 -- the opponent Smashed it
  cpu:think(view, DT)
  T.equal(cpu.plan.ball, second)
end

tests["once a Ball is past its face, it goes for the other one"] = function()
  local past, other = Ball.new({ x = 0, vx = 7.5 }), Ball.new({ x = -5, vx = 7.5 })
  local cpu, view = Cpu.new({ level = 1, random = Random.new(1) }), view_of(past, other)
  cpu:think(view, DT)
  T.equal(cpu.plan.shot ~= "ricochet" and cpu.plan.ball, past)
  past.x = 13.6
  cpu:think(view, DT)
  T.equal(cpu.plan.ball, other)
end

tests["it counts the Shot at one Ball as it turns to the other, and not a touch of the one it wasn't playing"] = function()
  local adaptive = Adaptive.new()
  local cpu = Cpu.new({ adaptive = adaptive, learns = true, random = Random.new(1) })
  local first, second = Ball.new({ x = 5, z = 6, vx = 7.5 }), Ball.new({ x = 0, vx = 7.5 })
  local view = view_of(first, second)
  cpu:think(view, DT)
  cpu:touched({ type = "return", kind = "plain", ball = second })
  cpu:touched({ type = "return", kind = "smash", ball = first })
  cpu:touched({ type = "return", kind = "plain", ball = second })
  first.vx = -7.5
  cpu:think(view, DT)
  T.equal(cpu.plan.ball, second)
  T.equal(adaptive:kept().book.shot.smash.tries, 1)
  T.equal(adaptive:kept().book.shot.plain.tries + adaptive:kept().book.shot.place.tries, 0)
end

local function learner(adaptive, seed)
  return Cpu.new({ adaptive = adaptive, learns = true, random = Random.new(seed) })
end

-- The Shots an Adaptive state has counted, such as "smash 1/1": Misses, then tries.
local function counted(adaptive)
  local shots = {}
  for shot, count in pairs(adaptive:kept().book.shot) do
    if count.tries > 0 then table.insert(shots, ("%s %d/%d"):format(shot, count.misses, count.tries)) end
  end
  table.sort(shots)
  return table.concat(shots, ", ")
end

tests["the end of a Rally tells an Adaptive opponent's level when its name changes, and nothing otherwise"] = function()
  local function told(skill, lost) return learner(Adaptive.new({ skill = skill }), 1):rally_over(Ball.new(), lost, false) end
  T.equal(told(1.4, true), "PRO")
  T.equal(told(1.6, false), "CLUB")
  T.equal(told(1.1, true), nil)
  T.equal(Cpu.new({ level = 3, random = Random.new(1) }):rally_over(Ball.new(), true, true), nil, "a fixed CPU level's news")
end

tests["a Side touch and then a Return off the face in one approach count one try, for the Return"] = function()
  local adaptive = Adaptive.new()
  told_approach(learner(adaptive, 2), { { type = "side_touch", first = true }, { type = "return", kind = "smash" } })
  T.equal(counted(adaptive), "smash 1/1")
end

tests["a Block counts as a Plain Return, whatever Shot it planned"] = function()
  for seed = 1, 30 do
    local adaptive = Adaptive.new({ skill = 3 })
    told_approach(learner(adaptive, seed), { { type = "return", kind = "block" } })
    T.equal(counted(adaptive), "plain 1/1", "seed " .. seed)
  end
end

tests["a Ball that something else turned back, as an end Wall does, counts as no Shot"] = function()
  local adaptive = Adaptive.new()
  told_approach(learner(adaptive, 1), {})
  T.equal(counted(adaptive), "")
end

tests["one that doesn't learn leaves the Adaptive state it follows as it was"] = function()
  local adaptive = Adaptive.new({ skill = 1.4 })
  local cpu = Cpu.new({ adaptive = adaptive, learns = false, random = Random.new(3) })
  T.equal(told_approach(cpu, { { type = "return", kind = "smash" } }), nil)
  T.equal(cpu:rally_over(Ball.new(), true, true), nil)
  T.equal(adaptive.skill, 1.4)
  T.equal(counted(adaptive), "")
end

tests["it counts the Shot as it met the Ball: a Smash wound up too late is a Plain Return"] = function()
  local plain = 0
  for x = 4, 6 do
    for seed = 1, 30 do
      local adaptive, rally, ball = Adaptive.new({ skill = 3 }), staggering_rally(x, (seed % 7 - 3) * 1.5)
      local hit = first_of(play_approach(learner(adaptive, seed), { ball = ball, rally = rally }), "return")
      if hit then
        T.equal(counted(adaptive), hit.kind .. " 0/1")
        if hit.kind == "plain" then plain = plain + 1 end
      end
    end
  end
  T.ok(plain >= 10, "only " .. plain)
end

-- How many Balls sliding across the Court met the end of a Champion's Paddle, with a book of its own.
local function ricochets_of(book)
  local ricochets = 0
  for seed = 1, 60 do
    local adaptive = Adaptive.new({ skill = 3, book = book })
    local before = adaptive:kept().book.shot.ricochet.tries
    local ball = Ball.new({ x = -10, z = (seed % 9 - 4) * 1.5, vx = Rally.SERVE_DX, vz = (seed % 2 == 1 and 1 or -1) * 2.5 })
    local events = play_approach(learner(adaptive, seed), { ball = ball })
    if first_of(events, "side_touch") then
      ricochets = ricochets + 1
      T.equal(first_of(events, "return"), nil)
      T.equal(adaptive:kept().book.shot.ricochet.tries, before + 1, "Ricochets counted")
    end
  end
  return ricochets
end

tests["it plays more Ricochets once they've made its opponent Miss, and counts each as one"] = function()
  local worked = { shot = { ricochet = { tries = 20, misses = 20 } } }
  local leaning = ricochets_of(worked)
  T.ok(leaning >= 12, "only " .. leaning .. " Side touches")
  T.ok(leaning > ricochets_of(nil), "no more than before it learnt")
end

tests["it sends more Placed shots to the side its opponent Misses on"] = function()
  local function sent_down(side)
    local down = 0
    for seed = 1, 60 do
      local adaptive = Adaptive.new({ skill = 3, book = { side = { [side] = { tries = 20, misses = 20 } } } })
      local _, back_at, shot = play_approach(learner(adaptive, seed), { ball = Ball.new({ x = -4, z = 0, vx = Rally.SERVE_DX, vz = 0 }) })
      if shot == "place" and back_at and back_at > 0 then down = down + 1 end
    end
    return down
  end
  local when_down, when_up = sent_down("down"), sent_down("up")
  T.ok(when_down > when_up + 5, ("%d down, and %d when up works"):format(when_down, when_up))
end

-- A Session with the CPU on both sides, and its CpuSides.
local function cpu_match(level, seed)
  local sides, random = { "cpu", "cpu" }, Random.new(seed)
  return Session.new({ kind = "match", sides = sides, random = random, pickup_random = Random.new(1) }),
    CpuSides.new({ kind = "match", sides = sides, level = level, random = random })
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

tests["a Champion beats a Rookie"] = function()
  local wins = 0
  for seed = 1, 3 do
    local sides, random = { "cpu", "cpu" }, Random.new(seed)
    local session = Session.new({ kind = "match", sides = sides, random = random, pickup_random = Random.new(1) })
    local rookie = CpuSides.new({ kind = "match", sides = { "cpu", "player" }, level = 1, random = random })
    local champion = CpuSides.new({ kind = "match", sides = { "player", "cpu" }, level = CHAMPION, random = random })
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
