-- Pong: a low buzz that pulls up to a note and holds it.
return {
  freq = 147,
  volume = 0.34,
  parts = {
    { model = synth.VA, morph = 1, amp = 2, hold = 60, decay = 160, slide = 5, slide_ms = 70 },
    { model = synth.FM2, timbre = 0.15, transpose = 12, hold = 60, decay = 220, slide = 5, slide_ms = 70 },
  },
}
