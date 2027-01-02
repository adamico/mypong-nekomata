-- Pong: two high blips, an octave apart.
return {
  freq = 587.33,
  volume = 0.22,
  parts = {
    { model = synth.VA, timbre = 0, morph = 0, aux = 1, hold = 30, decay = 30 },
    { model = synth.VA, timbre = 0, morph = 0, aux = 1, transpose = 12, delay = 80, hold = 30, decay = 160 },
  },
}
