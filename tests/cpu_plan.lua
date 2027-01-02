-- What the CPU opponent plans for a Ball: where it reads it will arrive, and which Shot it can play. How it then plays
-- the Shot is in tests/cpu.lua.

local Ball = require("src.ball")
local Court = require("src.court")
local CpuLevels = require("src.cpu_levels")
local CpuPlan = require("src.cpu_plan")
local Paddle = require("src.paddle")
local Random = require("src.random")
local Rally = require("src.rally")
local T = require("tests.support")

local tests = {}

local function always(number)
  return function() return number end
end

-- A CPU level that reads the Ball exactly and plays Plain Returns, but for `changes`.
local function level(changes)
  local all = {
    hustle = 1, react = 0, misread = 0, foresee = 1, tight = 0.1, smash = 0, place = 0, ricochet = 0, counter = 0,
    aim = 1, recover = 0,
  }
  for name, value in pairs(changes or {}) do all[name] = value end
  return all
end

-- The right Paddle's plan for a Ball, with every random number `roll`.
-- `halves` are half its own Paddle's length and its opponent's, a new one's unless given. One
-- at `pickup_z` waits on the Net, if given.
local function plan_for(ball, changes, roll, halves, pickup_z)
  local view = { balls = { ball }, me = Paddle.new(T.RIGHT), opponent = Paddle.new(T.LEFT), rally = Rally.new(), in_rally = true }
  view.pickup = pickup_z and { kind = "shield", z = pickup_z }
  if halves then
    view.me:resize(halves[1])
    view.opponent:resize(halves[2])
  end
  return CpuPlan.new(ball, view, level(changes), always(roll or 0), T.DT)
end

tests["one that foresees reads the Ball where a Wall sends it, and one that doesn't reads it where it is"] = function()
  local ball = Ball.new({ x = 0, z = 9, vx = 7.5, vz = 7.5 })
  local t, z = plan_for(ball):arrival_at_face(ball, T.RIGHT)
  T.near(t, 1.76, 1e-9) -- 13.2 to the face
  T.near(z, -3.8, 1e-9) -- 0.2 down to the Wall, then 13 back up
  T.near(select(2, plan_for(ball, { foresee = 0 }):arrival_at_face(ball, T.RIGHT)), 9, 1e-9)
end

tests["a misread is made good as the Ball nears"] = function()
  local ball = Ball.new({ x = 0, z = 0, vx = 7.5, vz = 0 })
  local plan = plan_for(ball, { misread = 1 }) -- a roll of 0 is as far up as it goes
  T.near(select(2, plan:arrival_at_face(ball, T.RIGHT)), -1, 1e-9)
  ball.x = 13.2 - 7.5 * 0.3
  T.near(select(2, plan:arrival_at_face(ball, T.RIGHT)), -0.5, 1e-9)
  ball.x = 13.2
  T.near(select(2, plan:arrival_at_face(ball, T.RIGHT)), 0, 1e-9)
end

tests["it plans a Smash only with the time to wind one up, and else a Plain Return"] = function()
  T.equal(plan_for(Ball.new({ x = 0, z = 0, vx = 7.5, vz = 0 }), { smash = 1 }).shot, "smash")
  T.equal(plan_for(Ball.new({ x = 12, z = 0, vx = 7.5, vz = 0 }), { smash = 1 }).shot, "plain")
end

tests["it Places a shot with the whole of its own face, and only where its Paddle can go"] = function()
  -- A Ball along the middle, and one beside the Wall that a Paddle meets with its end.
  for _, case in ipairs({ { 2.1, 0 }, { 3.2, 0 }, { 2.1, 9 }, { 3.2, 9 } }) do
    local half_h, z = case[1], case[2]
    local plan = plan_for(Ball.new({ x = -12, z = z, vx = 7.5, vz = 0 }), { place = 1 }, 0, { half_h, 2.1 })
    T.equal(plan.shot, "place")
    local segment = (plan.rel + half_h + 0.4) / ((half_h + 0.4) / 4) + 0.5
    T.near(segment, math.floor(segment + 0.5), 1e-9, "the middle of a segment of its own")
    T.ok(math.abs(z - plan.rel) <= 9.6 - half_h, "it would meet the Ball through the Wall")
  end
end

tests["it judges what its opponent can't reach by the length of their Paddle, not its own"] = function()
  -- It has time for little: off the segments beside its centre the Ball would reach the other end 4.4 from
  -- the middle, and nearer it off the others. A Paddle that covers all of those leaves it nothing to prefer.
  local function off_centre(halves)
    local plan = plan_for(Ball.new({ x = 12, z = 0, vx = 7.5, vz = 0 }), { place = 1 }, 0, halves)
    T.equal(plan.shot, "place")
    return math.abs(plan.rel)
  end
  T.near(off_centre({ 2.1, 2.1 }), 0.3125, 1e-9)
  T.ok(off_centre({ 2.1, 6 }) > 0.9, "against a Paddle that covers the middle of its end")
  T.near(off_centre({ 6, 2.1 }), 0.8, 1e-9, "with a longer Paddle of its own")
end

tests["of two Placed shots as good, it prefers the one that sends the Ball through the Pick-up"] = function()
  local function placed(pickup_z)
    return plan_for(Ball.new({ x = -12, vx = 7.5 }), { place = 1 }, 0, nil, pickup_z)
  end
  -- From the middle every Shot up has one down that's its mirror. At a Serve's speed the Ball goes up to 13 along the
  -- Court before the Net, so both end segments' paths are far from the middle there.
  local down, up = placed(6), placed(-6)
  T.equal(down.rel, -up.rel)
  T.equal(down.drive, -up.drive)
  T.ok(down.rel ~= 0 and down.rel ~= up.rel, "the same Shot for both")
end

-- Plays a Placed shot as planned, its Ball met at `z`. Returns how far from the Net's `pickup_z` it crosses the Net, and
-- whether it met a Wall on its way.
local function flown(plan, z, pickup_z)
  local rally, ball, met_wall = Rally.new(), Ball.new({ x = 13.2, z = z }), false
  local outcome = rally:face_return(ball, { player = T.ORANGE, at = plan.rel / 2.5, paddle_vz = plan.drive * 15 })
  ball.vx, ball.vz = outcome.vx, outcome.vz
  local court = Court.new(rally)
  while ball.x > 0 do
    for _, event in ipairs(court:step(ball, {}, T.DT)) do met_wall = met_wall or event.type == "wall" end
  end
  return math.abs(ball.z - pickup_z), met_wall
end

tests["it aims through a Pick-up anywhere on the Net, off the Walls too"] = function()
  local aimed, by_luck, off_a_wall, all = 0, 0, 0, 0
  for z = -8, 8, 2 do
    for pickup_z = -8, 8 do
      local ball = Ball.new({ x = -12, z = z, vx = 7.5 })
      all = all + 1
      if flown(plan_for(ball, { place = 1 }), z, pickup_z) <= 1.6 then by_luck = by_luck + 1 end
      local off, met_wall = flown(plan_for(ball, { place = 1 }, 0, nil, pickup_z), z, pickup_z)
      if off <= 1.6 then
        aimed = aimed + 1
        if met_wall then off_a_wall = off_a_wall + 1 end
      end
    end
  end
  T.ok(aimed > all * 0.6, ("%d of %d"):format(aimed, all))
  T.ok(aimed > by_luck * 2, ("%d, and %d by luck"):format(aimed, by_luck))
  T.ok(off_a_wall > 10, off_a_wall .. " off a Wall")
end

tests["a Rookie plans the same with a Pick-up as without"] = function()
  for seed = 1, 100 do
    local ball, plans = Ball.new({ x = -12, z = seed % 15 - 7, vx = 7.5 }), {}
    for i, pickup in ipairs({ false, { z = 7 - seed % 13 } }) do
      plans[i] = CpuPlan.new(ball, {
        balls = { ball }, me = Paddle.new(T.RIGHT), opponent = Paddle.new(T.LEFT), rally = Rally.new(), in_rally = true,
        pickup = pickup or nil,
      }, CpuLevels[1], Random.new(seed), T.DT)
    end
    for _, field in ipairs({ "shot", "rel", "drive", "twist_to" }) do T.equal(plans[2][field], plans[1][field], field) end
  end
end

tests["it doesn't aim for a Pick-up that the Ball coming at it is about to collect for its opponent"] = function()
  local ball = Ball.new({ x = -12, z = 6, vx = 7.5 })
  local function same_as_without(returned_by)
    ball.returned_by = returned_by
    local without, with = plan_for(ball, { place = 1 }), plan_for(ball, { place = 1 }, 0, nil, 7)
    return without.rel == with.rel and without.drive == with.drive
  end
  T.ok(same_as_without(T.CYAN), "it aims for one that will be gone")
  T.ok(not same_as_without(nil), "a Serve collects nothing, so it's still there")
end

tests["however likely its Shots are, a few Balls get a Plain Return"] = function()
  local ball = Ball.new({ x = 0, z = 0, vx = 7.5, vz = 0 })
  T.equal(plan_for(ball, { smash = 1 }, 0.94).shot, "smash")
  T.equal(plan_for(ball, { smash = 1 }, 0.96).shot, "plain")
end

tests["a Ricochet waits with its end half a unit clear of the Ball, wherever that passes nearest"] = function()
  -- A Paddle's half, 2.1, the Ball's radius, 0.4, and the gap, 0.5: 3 from the line the Ball takes.
  local me = Paddle.new(T.RIGHT)
  T.near(CpuPlan.ricochet_spot(me, 1, 2, 1), -2, 1e-9)
  T.near(CpuPlan.ricochet_spot(me, -1, 2, 1), 5, 1e-9)
  me:resize(3.1)
  T.near(CpuPlan.ricochet_spot(me, 1, 2, 1), -3, 1e-9, "with a Paddle a unit longer each way")
end

tests["it knows which side of its opponent the Ball will reach, bounces and all"] = function()
  local opponent = Paddle.new(T.LEFT)
  for _, case in ipairs({ { -3, 0, -1 }, { 3, 0, 1 }, { 0, 0, 1 }, { 9, 5, -1 } }) do
    T.equal(CpuPlan.side_reached(opponent, Ball.new({ x = 13.2, z = case[1], vx = -7.5, vz = case[2] })), case[3], "from " .. case[1])
  end
end

return tests
