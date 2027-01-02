-- A Rally's rules: its speed, each kind of Return, and the Rally length.

local Ball = require("src.ball")
local Rally = require("src.rally")
local T = require("tests.support")

local CYAN, ORANGE = T.CYAN, T.ORANGE

local tests = {}

-- A Smash of `ball` by `player` off the Backward half, after a wind-up of `wound`. The Ball leaves as the Rally says.
local function smash(rally, ball, player, wound)
  local outcome = rally:face_return(ball, { player = player, at = 0.5, swinging = true, face = 1, wound = wound or 3 })
  ball.vx, ball.vz = outcome.vx, outcome.vz
  return outcome
end

tests["a Rally starts at a Serve's speed, with no Returns"] = function()
  local rally = Rally.new()
  T.equal(rally.speed, Rally.SERVE_DX)
  T.equal(rally.speed, 7.5)
  T.equal(rally.steps, 0)
  T.equal(rally.length, 0)
  T.same_list(rally.returns, { 0, 0 })
end

tests["a Smash adds half a step, one or one and a half, by its wind-up"] = function()
  for wound, steps in ipairs({ 0.5, 1, 1.5 }) do
    local rally, ball = Rally.new(), Ball.new()
    local outcome = smash(rally, ball, CYAN, wound)
    T.equal(outcome.kind, "smash")
    T.equal(rally.steps, steps)
    T.equal(rally.speed, Rally.SERVE_DX + steps * Rally.SMASH_STEP)
    T.equal(outcome.vx, rally.speed)
    T.ok(ball.smashed)
  end
end

tests["a Plain Return never speeds the Rally up, and leaves at its speed across the Court"] = function()
  local rally, ball = Rally.new(), Ball.new()
  smash(rally, ball, CYAN)
  local outcome = rally:face_return(ball, { player = ORANGE, at = 0, paddle_vz = 10 })
  T.equal(outcome.kind, "plain")
  T.equal(outcome.vx, -rally.speed)
  T.equal(rally.speed, Rally.SERVE_DX + 1.5 * Rally.SMASH_STEP)
  T.ok(not ball.smashed)
end

tests["the struck segment sets a Plain Return's angle, and English pushes it further"] = function()
  local rally, ball = Rally.new(), Ball.new()
  local down = { [-0.9] = -12.99, [-0.7] = -10, [-0.4] = -5, [-0.1] = -1.25, [0.1] = 1.25, [0.4] = 5, [0.7] = 10, [1] = 12.99 }
  for at, vz in pairs(down) do
    T.near(rally:face_return(ball, { player = CYAN, at = at }).vz, vz, 0.001, "struck at " .. at)
  end
  T.near(rally:face_return(ball, { player = CYAN, at = 0.1, paddle_vz = 10 }).vz, 6.25, 1e-9, "moving down")
  T.near(rally:face_return(ball, { player = CYAN, at = 0.1, paddle_vz = -10 }).vz, -3.75, 1e-9, "moving up")
end

tests["a Return's angle stays within the limit, whatever the face's tilt"] = function()
  local rally, ball = Rally.new(), Ball.new()
  local outcome = rally:face_return(ball, { player = CYAN, at = 1, paddle_vz = 30, face_angle = 1 })
  T.ok(math.abs(math.atan(outcome.vz, outcome.vx)) <= Rally.RETURN_MAX_ANGLE + 1e-9)
end

tests["past three Speed steps a Smashed Ball Staggers a Plain Return"] = function()
  local rally, ball = Rally.new(), Ball.new()
  smash(rally, ball, CYAN)
  T.ok(not Rally.staggers(ball))
  smash(rally, ball, ORANGE)
  T.equal(rally.speed, Rally.STAGGER_DX)
  T.ok(rally:smashes_stagger())
  T.ok(Rally.staggers(ball))
  T.equal(rally:face_return(ball, { player = CYAN, at = 0 }).staggers, true)
end

tests["a Smash or a Block answers a Stagger without one"] = function()
  for kind, at in pairs({ smash = 0.5, block = -0.5 }) do
    local rally, ball = Rally.new(), Ball.new()
    smash(rally, ball, CYAN)
    smash(rally, ball, ORANGE)
    local outcome = rally:face_return(ball, { player = CYAN, at = at, swinging = true, face = 1, wound = 1 })
    T.equal(outcome.kind, kind)
    T.equal(outcome.staggers, false)
  end
end

tests["a slow Smash still Staggers nothing once another Ball's has sped the Rally up"] = function()
  local rally, slow, fast = Rally.new(), Ball.new(), Ball.new()
  smash(rally, slow, CYAN)
  smash(rally, fast, CYAN)
  T.equal(Rally.staggers(fast), true)
  T.equal(Rally.staggers(slow), false)
  T.equal(rally:face_return(slow, { player = ORANGE, at = 0 }).staggers, false)
end

tests["a Block leaves slow, never slower than a Serve, and puts out the Fire look but keeps the Rally's speed"] = function()
  local rally, ball = Rally.new(), Ball.new()
  smash(rally, ball, CYAN)
  smash(rally, ball, ORANGE)
  local speed = rally.speed
  local outcome = rally:face_return(ball, { player = CYAN, at = -0.5, swinging = true, face = 1, incoming = speed })
  T.equal(outcome.kind, "block")
  T.equal(outcome.vx, math.max(Rally.SERVE_DX, speed * Rally.BLOCK_FACTOR))
  T.ok(ball.blocked)
  T.ok(not ball.smashed)
  T.equal(rally.speed, speed)
  local slow = rally:face_return(ball, { player = ORANGE, at = 0.5, swinging = true, face = -1, incoming = 1 })
  T.equal(slow.vx, -Rally.SERVE_DX)
end

tests["a Side touch counts for the Rally length and the Returns, never speeds the Rally up, and ends the look"] = function()
  local rally, ball = Rally.new(), Ball.new()
  smash(rally, ball, CYAN)
  local speed = rally.speed
  rally:side_touch(ball, ORANGE)
  T.equal(rally.length, 2)
  T.same_list(rally.returns, { 1, 1 })
  T.equal(rally.speed, speed)
  T.ok(not ball.smashed)
end

tests["a Serve starts a Match's Rally again from a Serve's speed, and keeps the Playground's"] = function()
  local match, ball = Rally.new(), Ball.new()
  smash(match, ball, CYAN)
  match:serve(false)
  T.equal(match.speed, Rally.SERVE_DX)
  T.equal(match.length, 0)
  T.same_list(match.returns, { 0, 0 })
  local playground = Rally.new()
  playground:set_steps(4)
  smash(playground, ball, CYAN)
  playground:serve(true)
  T.equal(playground.steps, 5.5)
  T.equal(playground.length, 0)
end

tests["an end Wall starts the Rally length again and ends the look, at the Rally's speed"] = function()
  local rally, ball = Rally.new(), Ball.new()
  smash(rally, ball, CYAN)
  T.equal(rally:wall_bounce(ball), rally.speed)
  T.equal(rally.length, 0)
  T.same_list(rally.returns, { 0, 0 })
  T.ok(not ball.smashed)
end

tests["the Rally's speed is capped, and the Playground's steps held within their range"] = function()
  local rally, ball = Rally.new(), Ball.new()
  for i = 1, 100 do smash(rally, ball, i % 2 + 1) end
  T.equal(rally.speed, Rally.MAX_DX)
  T.equal(rally:set_steps(-3), Rally.SERVE_DX)
  rally:set_steps(99)
  T.equal(rally.steps, Rally.PLAYGROUND_MAX_STEPS)
end

return tests
