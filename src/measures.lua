-- The Court's and the pieces' measures, in Court units (one is 10 C64 pixels). `x` runs across
-- the Court from cyan's end to orange's, `z` down it, and (0, 0) is its centre.

local Measures = {}

Measures.HALF_W, Measures.HALF_H = 16, 9.6
Measures.BALL_R = 0.4

-- Half the length a Paddle starts with: how long one is now is for that Paddle to say (src/paddle.lua).
Measures.PADDLE_HALF_H, Measures.PADDLE_W = 2.1, 0.8
Measures.PADDLE_X = 14

-- How far up or down the Court a Ball's centre can be, and how far across a Paddle's face is, upright.
Measures.BALL_MAX_Z = Measures.HALF_H - Measures.BALL_R
Measures.FACE_X = Measures.PADDLE_X - Measures.PADDLE_W / 2

-- A Paddle's body is a capsule, a line along it this thick around.
Measures.CAPSULE_R = Measures.PADDLE_W / 2

-- How far across the Ball must be to have left the Court.
Measures.EDGE_X = Measures.HALF_W + Measures.BALL_R * 2

return Measures
