-- Pong: two soft blips a fourth apart.
return {
  freq = 784,
  volume = 0.31,
  parts = {
    { model = synth.VA, timbre = 0, morph = 0, aux = 1, hold = 40, decay = 15 },
    { model = synth.VA, timbre = 0, morph = 0, aux = 1, transpose = 5, delay = 60, hold = 30, decay = 200 },
  },
}
