-- Pong: pulled in with a rising suck, and stopped dead.
return {
  freq = 220,
  volume = 0.5,
  parts = {
    {
      model = synth.FILTERED_NOISE, timbre = 0.8, harmonics = 0.5, morph = 0.7, transpose = 12,
      attack = 90, hold = 10, decay = 5, slide = 24, slide_ms = 100, amp = 2,
    },
    { model = synth.FM2, timbre = 0.15, delay = 100, hold = 10, decay = 60 },
  },
}
