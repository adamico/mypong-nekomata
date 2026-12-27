-- Pong: two bright blips, the second a fifth up.
return {
  freq = 880,
  volume = 0.32,
  parts = {
    { model = synth.VA, morph = 1, amp = 3, hold = 50, decay = 20 },
    { model = synth.VA, morph = 1, transpose = 7, delay = 90, amp = 3, hold = 60, decay = 220 },
  },
}
