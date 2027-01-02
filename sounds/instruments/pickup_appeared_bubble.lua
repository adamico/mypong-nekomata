-- Pong and air hockey: a bubble rising onto the Net.
return {
  freq = 392,
  volume = 0.3,
  parts = {
    { model = synth.FM2, timbre = 0.05, decay = 120, slide = 7, slide_ms = 90 },
    { model = synth.FM2, timbre = 0.05, transpose = 7, delay = 110, decay = 160, slide = 5, slide_ms = 90 },
  },
}
