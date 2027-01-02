-- The Court's collisions: the Ball against the Walls and the Paddles, and its way out.

local Ball = require("src.ball")
local Court = require("src.court")
local Measures = require("src.measures")
local Paddle = require("src.paddle")
local Rally = require("src.rally")
local T = require("tests.support")

local DT = T.DT
local HALF_W, HALF_H, BALL_R = Measures.HALF_W, Measures.HALF_H, Measures.BALL_R
local PADDLE_X, PADDLE_W = Measures.PADDLE_X, Measures.PADDLE_W

local tests = {}

-- A Court for a fresh Rally, with both Paddles at the middle of their ends.
local function set_up(options)
  local rally = Rally.new()
  return { rally = rally, court = Court.new(rally, options), paddles = { Paddle.new(T.LEFT), Paddle.new(T.RIGHT) } }
end

-- Steps the Court until something happens or `seconds` run out; returns that step's events.
local function run(on, ball, seconds)
  local t = 0
  while t < seconds - 1e-9 do
    local events = on.court:step(ball, on.paddles, DT)
    if #events > 0 then return events end
    t = t + DT
  end
  return {}
end

-- A Ball 0.1 in front of `paddle`'s face, `along` it (positive is down the Court), flying straight at it.
local function ball_at_face(paddle, along, speed)
  local x, z = paddle:from_local(-paddle.side * (PADDLE_W / 2 + BALL_R + 0.1), along)
  return Ball.new({ x = x, z = z, vx = paddle.side * (speed or 30), vz = 0 })
end

-- Steps `paddle` driven `dir` and the Court after it, as the game does, for `seconds`; returns
-- every Side touch and calls `each` after every step with that step's Side touches.
local function drive(on, ball, paddle, dir, seconds, each)
  local touches, t = {}, 0
  while t < seconds - 1e-9 do
    paddle:step({ dir = dir, fire = false }, DT)
    local now = {}
    for _, event in ipairs(on.court:step(ball, on.paddles, DT)) do
      if event.type == "side_touch" then
        table.insert(now, event)
        table.insert(touches, event)
      end
    end
    if each then each(now) end
    t = t + DT
  end
  return touches
end

tests["a Ball past the edge of the Court is reported as left on that side, and nothing else"] = function()
  local on = set_up()
  local ball = Ball.new({ x = 10, z = 8, vx = 20, vz = 0 })
  local events = run(on, ball, 1)
  T.equal(#events, 1)
  T.equal(events[1].type, "left")
  T.equal(events[1].side, T.RIGHT)
  T.ok(ball.x > Measures.EDGE_X)
end

tests["the Ball bounces off the top and bottom Walls at the speed it came"] = function()
  for _, way in ipairs({ -1, 1 }) do
    local on = set_up()
    local ball = Ball.new({ x = 0, z = way * 9, vx = 2, vz = way * 12 })
    local events = run(on, ball, 1)
    T.same_list(T.pluck(events, "type"), { "wall" })
    T.equal(events[1].z, way * HALF_H)
    T.equal(ball.vx, 2)
    T.equal(ball.vz, -way * 12)
    T.ok(math.abs(ball.z) <= HALF_H - BALL_R)
  end
end

tests["the Ball comes back off a face at the Rally's speed, with the struck segment's angle and English"] = function()
  for _, side in ipairs({ T.LEFT, T.RIGHT }) do
    for _, case in ipairs({ { 0.1, 0, 1.25 }, { -0.1, 0, -1.25 }, { 2.4, 0, 12.99 }, { 0.1, 1, 8.75 } }) do
      local along, dir, vz = table.unpack(case)
      local on = set_up()
      local paddle = on.paddles[side < 0 and 1 or 2]
      for _ = 1, 24 * math.abs(dir) do paddle:step({ dir = dir, fire = false }, DT) end
      paddle:hold()
      local ball = ball_at_face(paddle, along)
      local events = on.court:step(ball, on.paddles, DT)
      T.same_list(T.pluck(events, "type"), { "return" })
      T.equal(events[1].kind, "plain")
      T.equal(events[1].paddle, paddle)
      T.equal(ball.vx, -side * 7.5)
      T.near(ball.vz, vz, 0.001, ("struck at %s, moving %s"):format(along, dir))
    end
  end
end

-- The Plain Return off each segment at a Serve's speed: its speed along the Court, held to 60 degrees.
local SEGMENT_VZ = { -12.99, -10, -5, -1.25, 1.25, 5, 10, 12.99 }

tests["a Paddle of another length meets the Ball along its whole face, in the same 8 segments stretched with it"] = function()
  for _, side in ipairs({ T.LEFT, T.RIGHT }) do
    -- Its half and the Ball's radius, 0.4, are 4 segments.
    for half_h, segment_h in pairs({ [3.2] = 0.9, [1.6] = 0.5 }) do
      for segment, vz in ipairs(SEGMENT_VZ) do
        for _, within in ipairs({ 0.02, 0.98 }) do
          local on = set_up()
          local paddle = on.paddles[side < 0 and 1 or 2]
          paddle:resize(half_h)
          local ball = ball_at_face(paddle, (segment - 5 + within) * segment_h)
          local events = on.court:step(ball, on.paddles, DT)
          T.same_list(T.pluck(events, "type"), { "return" })
          T.near(ball.vz, vz, 0.001, ("segment %d of a half of %s"):format(segment, half_h))
        end
      end
      local on = set_up()
      local paddle = on.paddles[side < 0 and 1 or 2]
      paddle:resize(half_h)
      T.equal(#on.court:step(ball_at_face(paddle, 4.02 * segment_h), on.paddles, DT), 0, "events past its end")
    end
  end
end

-- Winds `paddle` up `wound` steps with its face turned down, lets go, and steps `swing_steps` into the Swing.
local function swing_down(paddle, wound, swing_steps)
  paddle:step({ dir = 0, fire = false }, DT)
  paddle:step({ dir = 1, fire = true }, DT)
  for _ = 1, 60 do
    if paddle.stroke:amount() < wound then paddle:step({ dir = 1, fire = true }, DT) end
  end
  for _ = 1, swing_steps do paddle:step({ dir = 0, fire = false }, DT) end
  T.ok(paddle.stroke:is_swinging() and paddle:rot() ~= 0)
end

tests["in a Swing a Paddle Smashes off its Backward half and Blocks off its Forward half, square to its face"] = function()
  for _, side in ipairs({ T.LEFT, T.RIGHT }) do
    for along, kind in pairs({ [1.2] = "smash", [-1.2] = "block" }) do
      local on = set_up()
      local paddle = on.paddles[side < 0 and 1 or 2]
      swing_down(paddle, 3, 2)
      paddle:hold()
      local ball = ball_at_face(paddle, along)
      local events = on.court:step(ball, on.paddles, DT)
      T.same_list(T.pluck(events, "type"), { "return" })
      T.equal(events[1].paddle, paddle)
      T.equal(events[1].kind, kind)
      T.ok(ball.vx * -side > 0, "the Ball goes back")
      local rot = paddle:rot()
      T.near(ball.vx * math.sin(rot) + ball.vz * math.cos(rot), 0, 1e-9, "speed along the face")
    end
  end
end

-- Where a point `lx` across and `lz` along a Paddle at `z` turned `rot` is on the Court.
local function on_court(side, z, rot, lx, lz)
  return side * PADDLE_X + lx * math.cos(rot) + lz * math.sin(rot), z - lx * math.sin(rot) + lz * math.cos(rot)
end

tests["a face swung onto a near-still Ball is a Return"] = function()
  for _, side in ipairs({ T.LEFT, T.RIGHT }) do
    local on = set_up()
    local paddle = on.paddles[side < 0 and 1 or 2]
    swing_down(paddle, 3, 2)
    T.ok(paddle:rot() ~= paddle.prev_rot)
    local face_x, along = -side * (PADDLE_W / 2 + BALL_R), 1.2
    local x0, z0 = on_court(side, paddle.prev_z, paddle.prev_rot, face_x, along)
    local x1, z1 = on_court(side, paddle.z, paddle:rot(), face_x, along)
    local ball = Ball.new({ x = (x0 + x1) / 2, z = (z0 + z1) / 2, vx = side * 0.5, vz = 0 })
    local events = on.court:step(ball, on.paddles, DT)
    T.same_list(T.pluck(events, "type"), { "return" })
    T.equal(events[1].kind, "smash")
    T.ok(ball.vx * -side > 0, "the Ball goes back")
  end
end

tests["a Plain Return of a fast Smash Staggers the Paddle that made it, reported after the Return"] = function()
  for _, side in ipairs({ T.LEFT, T.RIGHT }) do
    local on = set_up()
    local paddle = on.paddles[side < 0 and 1 or 2]
    on.rally:set_steps(2)
    local ball = ball_at_face(paddle, 0)
    on.rally:face_return(ball, { player = side < 0 and T.ORANGE or T.CYAN, at = 0.5, swinging = true, face = 1, wound = 2 })
    ball.vx = side * on.rally.speed
    T.ok(Rally.staggers(ball))
    local events = on.court:step(ball, on.paddles, DT)
    T.same_list(T.pluck(events, "type"), { "return", "stagger" })
    T.equal(events[1].kind, "plain")
    T.equal(events[2].paddle, paddle)
    T.ok(paddle.stroke:is_staggered())
  end
end

tests["a Ball pushed along by a Paddle's end is one Side touch however many steps it stays against it"] = function()
  for _, side in ipairs({ T.LEFT, T.RIGHT }) do
    local on = set_up()
    local paddle = on.paddles[side < 0 and 1 or 2]
    local touches = drive(on, Ball.new({ x = side * PADDLE_X, z = -3, vx = 0, vz = 0 }), paddle, -1, 1)
    T.ok(#touches > 1, #touches .. " steps against the Paddle")
    local first = 0
    for _, touch in ipairs(touches) do
      if touch.first then first = first + 1 end
      T.equal(touch.paddle, paddle)
    end
    T.equal(first, 1)
    T.same_list(on.rally.returns, side < 0 and { 1, 0 } or { 0, 1 })
  end
end

tests["a Ball pinned between a Paddle's end and a Wall never stalls and never passes through the Wall"] = function()
  for _, side in ipairs({ T.LEFT, T.RIGHT }) do
    local on = set_up()
    local paddle = on.paddles[side < 0 and 1 or 2]
    local ball = Ball.new({ x = side * PADDLE_X, z = -HALF_H + BALL_R + 0.05, vx = 0, vz = 0 })
    local touched = false
    drive(on, ball, paddle, -1, 1.5, function(touches)
      T.ok(math.abs(ball.z) <= HALF_H - BALL_R + 1e-9, "the Ball is through the Wall at " .. ball.z)
      touched = touched or #touches > 0
      if touched then T.ok(math.abs(ball.vx) > 1, "the Ball stalls across the Court at " .. ball.vx) end
    end)
    T.ok(touched)
    T.ok(math.abs(ball.x) < PADDLE_X - PADDLE_W / 2 - BALL_R, "the Ball gets away from the Paddle, towards the Net")
  end
end

tests["a Paddle out of play for a step forgets its touch, so its next touch counts again"] = function()
  local on = set_up()
  local paddle = on.paddles[2]
  local ball = Ball.new({ x = PADDLE_X, z = -3, vx = 0, vz = 0 })
  -- Steps the Paddle up and the Court with `in_play`; returns the step's Side touches.
  local function touches_of(in_play)
    paddle:step({ dir = -1, fire = false }, DT)
    local touches = {}
    for _, event in ipairs(on.court:step(ball, in_play, DT)) do
      if event.type == "side_touch" then table.insert(touches, event) end
    end
    return touches
  end
  while #touches_of(on.paddles) == 0 do T.ok(ball.z > -HALF_H) end
  T.equal(on.rally.returns[2], 1)
  touches_of({ on.paddles[1] })
  local back = touches_of(on.paddles)
  T.equal(#back, 1)
  T.equal(back[1].first, true)
  T.equal(on.rally.returns[2], 2)
end

tests["with end Walls the Ball bounces back at the Rally's speed instead of leaving the Court"] = function()
  local on = set_up({ end_walls = true })
  local ball = Ball.new({ x = 10, z = 8, vx = 20, vz = 0 })
  local events = run(on, ball, 1)
  T.same_list(T.pluck(events, "type"), { "end_wall" })
  T.equal(events[1].side, T.RIGHT)
  T.equal(ball.vx, -on.rally.speed)
  T.ok(ball.x <= HALF_W - BALL_R)
end

return tests
