-- Pong: two quick blips, a sixth up.
return {
  freq = 523.25,
  volume = 0.3,
  parts = {
    { model = synth.VA, timbre = 0, morph = 0, aux = 1, hold = 40, decay = 20 },
    { model = synth.VA, timbre = 0, morph = 0, aux = 1, transpose = 9, delay = 65, hold = 45, decay = 220 },
  },
}
