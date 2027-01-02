-- Pong: a buzz that bends up as the Ball springs back.
return {
  freq = 196,
  volume = 0.36,
  parts = {
    { model = synth.VA, morph = 1, amp = 2, hold = 30, decay = 180, slide = 12, slide_ms = 120 },
    { model = synth.FM2, timbre = 0.3, transpose = 12, decay = 260, slide = 7, slide_ms = 150 },
  },
}
