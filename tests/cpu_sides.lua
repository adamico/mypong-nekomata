-- The CPU opponents of a Session: whose input they give, and when the Adaptive CPU level learns.

local Adaptive = require("src.adaptive")
local Ball = require("src.ball")
local CpuSides = require("src.cpu_sides")
local PickupSupport = require("tests.pickup_support")
local Random = require("src.random")
local Session = require("src.session")
local T = require("tests.support")

local DT = T.DT
local CHAMPION = 4

local tests = {}

-- A Session with the CPU on both sides, and its CpuSides.
local function cpu_match(level, seed)
  local sides, random = { "cpu", "cpu" }, Random.new(seed)
  return Session.new({ kind = "match", sides = sides, random = random, pickup_random = Random.new(1) }),
    CpuSides.new({ kind = "match", sides = sides, level = level, random = random })
end

local NOTHING = { { dir = 0, fire = false }, { dir = 0, fire = false } }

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
  local session = Session.new({ kind = "match", sides = sides, random = random, pickup_random = Random.new(1) })
  local cpu_sides = CpuSides.new({ kind = "match", sides = sides, level = 1, random = random })
  local mine = { dir = -1, fire = true }
  local inputs = cpu_sides:inputs(session, { mine, NOTHING[2] }, DT)
  T.equal(inputs[T.CYAN], mine)
  T.ok(inputs[T.ORANGE] ~= NOTHING[2], "orange's comes from the CPU opponent")
end

tests["it says at which CPU level each side is played, Adaptive being one of its own"] = function()
  for _, level in ipairs({ CHAMPION, Adaptive.LEVEL }) do
    local cpu_sides = CpuSides.new({
      kind = "match", sides = { "player", "cpu" }, level = level, adaptive = Adaptive.new({ skill = 3 }), random = Random.new(1),
    })
    T.equal(cpu_sides:level_of(T.ORANGE), level)
    T.equal(cpu_sides:level_of(T.CYAN), nil, "the player's own side")
  end
end

-- A Session of a kind at the Adaptive CPU level, with the CPU opponents of its sides.
local function adaptive_session(kind, sides, seed)
  local random, adaptive = Random.new(seed), Adaptive.new()
  local session = Session.new({ kind = "match", sides = sides, random = random, pickup_random = Random.new(1) })
  return session, CpuSides.new({ kind = kind, sides = sides, level = Adaptive.LEVEL, adaptive = adaptive, random = random })
end

-- Plays it for so many seconds, with a player who stands still. Returns the news of CPU levels.
local function play_on(session, cpu_sides, seconds)
  local news = {}
  for _ = 1, seconds / DT do
    local events = session:step(cpu_sides:inputs(session, NOTHING, DT), DT)
    for _, change in ipairs(cpu_sides:react(events)) do table.insert(news, change) end
  end
  return news
end

tests["in a one-player Match the Adaptive level eases off as the player Misses, and tells of each new level"] = function()
  local session, cpu_sides = adaptive_session("match", { "player", "cpu" }, 1)
  local news = play_on(session, cpu_sides, 60)
  T.equal(#news, 1)
  T.equal(news[1].level, "ROOKIE")
  T.equal(news[1].player, T.ORANGE)
  T.equal(news[1].steps_up, false)
  local learnt = cpu_sides:learnt()
  T.ok(learnt and learnt.skill < 1, "it hasn't eased off")
  T.ok(learnt and learnt.book.side.up.tries + learnt.book.side.down.tries > 0, "it has counted no Shot")
end

tests["it steps up when it's the one who Misses, whichever side it plays"] = function()
  for player, sides in ipairs({ { "cpu", "player" }, { "player", "cpu" } }) do
    local _, cpu_sides = adaptive_session("match", sides, 1)
    local miss, all = { type = "miss", player = player }, {}
    for _ = 1, 3 do
      for _, change in ipairs(cpu_sides:react({ miss })) do table.insert(all, change) end
    end
    T.equal(#all, 1)
    T.equal(all[1].level, "PRO")
    T.equal(all[1].steps_up, true)
    T.equal(cpu_sides:learnt().skill, 1.75)
  end
end

tests["outside a one-player Match it plays at its level and learns nothing"] = function()
  for _, case in ipairs({ { "playground", { "player", "cpu" } }, { "match", { "cpu", "cpu" } } }) do
    local session, cpu_sides = adaptive_session(case[1], case[2], 1)
    T.equal(#play_on(session, cpu_sides, 60), 0, case[1] .. "'s news")
    T.equal(cpu_sides:learnt(), nil)
    T.equal(cpu_sides.cpus[T.ORANGE].adaptive.skill, 1)
  end
end

-- Has the CPU opponent on orange's side catch a Ball in the first Rally, with a Split waiting on the Net at `pickup_z`, if
-- given, and plays on until it's let go of and someone collects that or meets the Ball. Returns how long it held the
-- Ball in steps, its `kind` of Return, and whether it collected: nil if it played a Shot that isn't caught.
local function caught_and_let_go(session, cpu_sides, pickup_z)
  while session.phase ~= "rally" do session:step(NOTHING, DT) end
  session.balls = { Ball.new({ x = 0, vx = 7.5 }) }
  PickupSupport.give(session, T.ORANGE, "magnet")
  if pickup_z then PickupSupport.wait_on_net(session, "split", pickup_z) end
  local caught, let_go
  for step = 1, 8 / DT do
    local events = session:step(cpu_sides:inputs(session, NOTHING, DT), DT)
    cpu_sides:react(events)
    for _, event in ipairs(events) do
      if event.type == "catch" then caught = step end
      if event.type == "side_touch" and not caught then return nil end
      if event.type == "return" and not let_go then
        if not caught then return nil end
        let_go = { steps = step - caught, kind = event.kind, collected = false }
      elseif event.type == "pickup_collected" then
        let_go.collected = event.player == T.ORANGE
        return let_go
      elseif let_go and (event.type == "return" or event.type == "miss") then
        return let_go
      end
    end
  end
  return let_go
end

tests["a CPU opponent lets go of its Catch within a second, with a Placed shot or a Smash"] = function()
  for level = 1, Adaptive.LEVEL do
    local kinds = { plain = 0, smash = 0, block = 0 }
    for seed = 1, 30 do
      local session, cpu_sides = cpu_match(level, seed)
      if level == Adaptive.LEVEL then session, cpu_sides = adaptive_session("match", { "player", "cpu" }, seed) end
      local let_go = caught_and_let_go(session, cpu_sides)
      if let_go then
        kinds[let_go.kind] = kinds[let_go.kind] + 1
        T.ok(let_go.steps <= 120, let_go.steps .. " steps")
      end
    end
    T.equal(kinds.block, 0, "Blocks at level " .. level)
    T.ok(kinds.smash >= 4, kinds.smash .. " Smashes at level " .. level)
    -- Rookie plays no Placed shots.
    if level == 1 then T.equal(kinds.plain, 0, "Rookie's") else T.ok(kinds.plain >= 4, "too few Placed at level " .. level) end
  end
end

tests["a Champion lets go of more of its Placed shots through the Pick-up than Club"] = function()
  local function share_collected(level)
    local placed, collected = 0, 0
    for seed = 1, 60 do
      local session, cpu_sides = cpu_match(level, seed)
      local let_go = caught_and_let_go(session, cpu_sides, (seed % 9 - 4) * 2)
      if let_go and let_go.kind == "plain" then
        placed = placed + 1
        if let_go.collected then collected = collected + 1 end
      end
    end
    return collected / placed
  end
  local champion, club = share_collected(CHAMPION), share_collected(2)
  T.ok(champion > club + 0.1, ("%.2f, and Club %.2f"):format(champion, club))
end

tests["the Adaptive level counts a Catch's Shot once, as it let go of it"] = function()
  local kinds = {}
  for seed = 1, 30 do
    local session, cpu_sides = adaptive_session("match", { "player", "cpu" }, seed)
    local let_go = caught_and_let_go(session, cpu_sides)
    if let_go then
      local shots, tries = cpu_sides:learnt().book.shot, 0
      for _, count in pairs(shots) do tries = tries + count.tries end
      T.equal(tries, 1)
      T.equal(shots[let_go.kind == "smash" and "smash" or "place"].tries, 1, let_go.kind)
      kinds[let_go.kind] = true
    end
  end
  T.ok(kinds.smash and kinds.plain, "not both Shots seen")
end

-- How often each of `counts` came up, by name: its `tries` or its `misses`.
local function tally(counts, field)
  local tally = {}
  for name, count in pairs(counts) do tally[name] = count[field] end
  return tally
end

-- The one name that came up more often in `now` than in `before`, or nil.
local function gained(before, now)
  for name, count in pairs(now) do
    if count > before[name] then return name end
  end
end

-- A one-player Match in which an Adaptive CPU opponent, orange, has returned two Balls in turn. Returns the two, with
-- the `shot` it counted for each and the `side` it sent it to, or nil if it didn't return both.
local function two_returned(seed)
  local session, cpu_sides = adaptive_session("match", { "player", "cpu" }, seed)
  while session.phase ~= "rally" do session:step(NOTHING, DT) end
  session.balls = { Ball.new({ x = 9, vx = 7.5 }), Ball.new({ x = 2, vx = 7.5 }) }
  local sent, touched, before = {}, {}, cpu_sides:learnt().book
  for _ = 1, 2.5 / DT do
    local inputs = cpu_sides:inputs(session, NOTHING, DT)
    local now = cpu_sides:learnt().book
    local shot = gained(tally(before.shot, "tries"), tally(now.shot, "tries"))
    if shot then
      table.insert(sent, {
        ball = touched[#sent + 1], shot = shot, side = gained(tally(before.side, "tries"), tally(now.side, "tries")),
      })
    end
    before = now
    if #sent == 2 then return session, cpu_sides, sent end
    local events = session:step(inputs, DT)
    cpu_sides:react(events)
    for _, event in ipairs(events) do
      if event.type == "return" or event.type == "side_touch" and event.first then table.insert(touched, event.ball) end
    end
  end
end

-- Has `ball` fly past `player`, and the CPU opponents know of it. Returns the event.
local function let_past(session, cpu_sides, ball, player)
  local side = player == T.CYAN and -1 or 1
  ball.x, ball.z, ball.vx, ball.vz = side * 16.5, 8, side * 7.5, 0
  for _ = 1, 60 do
    local events = session:step(NOTHING, DT)
    cpu_sides:react(events)
    for _, event in ipairs(events) do
      if event.ball == ball and (event.type == "lost_ball" or event.type == "miss") then return event end
    end
  end
  error("it never left", 2)
end

-- Fails unless these Shots and sides, each with its number, are all that counts as having worked.
local function worked(cpu_sides, shots, sides)
  local book = cpu_sides:learnt().book
  for name, misses in pairs(tally(book.shot, "misses")) do T.equal(misses, shots[name] or 0, name) end
  for name, misses in pairs(tally(book.side, "misses")) do T.equal(misses, sides[name] or 0, name) end
end

tests["with two Balls, each Shot that the opponent lets past counts as having worked, for a Lost Ball too"] = function()
  local differ = 0
  for seed = 1, 60 do
    local session, cpu_sides, sent = two_returned(seed)
    if session and sent[1].shot ~= sent[2].shot then
      differ = differ + 1
      local first, second = sent[1], sent[2]
      local skill = cpu_sides:learnt().skill
      T.equal(let_past(session, cpu_sides, first.ball, T.CYAN).type, "lost_ball")
      worked(cpu_sides, { [first.shot] = 1 }, { [first.side] = 1 })
      T.equal(cpu_sides:learnt().skill, skill, "a Lost Ball ends no Rally")
      T.equal(let_past(session, cpu_sides, second.ball, T.CYAN).type, "miss")
      local sides = { [first.side] = 1 }
      sides[second.side] = (sides[second.side] or 0) + 1
      worked(cpu_sides, { [first.shot] = 1, [second.shot] = 1 }, sides)
    end
  end
  T.ok(differ >= 5, "only " .. differ .. " with two Shots")
end

-- The first Match above to come up, whatever the Shots.
local function first_two_returned()
  for seed = 1, 60 do
    local session, cpu_sides, sent = two_returned(seed)
    if session then return session, cpu_sides, sent end
  end
end

tests["a Lost Ball of its own teaches it no Shot, and the other Ball's still counts"] = function()
  local session, cpu_sides, sent = first_two_returned()
  T.equal(let_past(session, cpu_sides, sent[2].ball, T.ORANGE).type, "lost_ball")
  worked(cpu_sides, {}, {})
  let_past(session, cpu_sides, sent[1].ball, T.CYAN)
  worked(cpu_sides, { [sent[1].shot] = 1 }, { [sent[1].side] = 1 })
end

tests["a Shot that collects a Split counts as having worked once, whichever Ball gets past"] = function()
  local session, cpu_sides, sent = first_two_returned()
  local first = sent[1]
  local second = Ball.new()
  cpu_sides:react({ { type = "split", ball = first.ball, second = second, player = T.ORANGE } })
  session.balls = { second, first.ball }
  let_past(session, cpu_sides, second, T.CYAN)
  worked(cpu_sides, { [first.shot] = 1 }, { [first.side] = 1 })
  let_past(session, cpu_sides, first.ball, T.CYAN)
  worked(cpu_sides, { [first.shot] = 1 }, { [first.side] = 1 })
end

tests["a Ball that touched its Paddle while it played the other one has no Shot of its any more"] = function()
  local session, cpu_sides, sent = first_two_returned()
  local first = sent[1].ball
  cpu_sides:react({ { type = "return", kind = "plain", paddle = session.paddles[T.ORANGE], ball = first } })
  let_past(session, cpu_sides, first, T.CYAN)
  worked(cpu_sides, {}, {})
end

tests["a CPU opponent lets go of its Catch in time to meet the other Ball"] = function()
  for level = 2, CHAMPION do
    for seed = 1, 20 do
      local session, cpu_sides = cpu_match(level, seed)
      while session.phase ~= "rally" do session:step(NOTHING, DT) end
      session.balls = { Ball.new({ x = 9, vx = 7.5 }), Ball.new({ x = 4, vx = 7.5 }) }
      PickupSupport.give(session, T.ORANGE, "magnet")
      local held
      for _ = 1, 2 / DT do
        for _, event in ipairs(session:step(cpu_sides:inputs(session, NOTHING, DT), DT)) do
          if event.type == "catch" then held = event.ball end
          if event.type == "return" and event.ball ~= held then T.ok(not (held and held.catch), "it still holds one") end
        end
      end
    end
  end
end

tests["at a fixed CPU level nothing is learnt"] = function()
  local session, cpu_sides = cpu_match(CHAMPION, 1)
  T.equal(#play_on(session, cpu_sides, 30), 0)
  T.equal(cpu_sides:learnt(), nil)
end

return tests
