-- Tennis: a racket sweeping through the air.
return {
  model = synth.FILTERED_NOISE,
  harmonics = 0.5,
  timbre = 1,
  morph = 0.45,
  freq = 420,
  volume = 0.63,
  mods = {
    { shape = synth.AHD, dest = synth.LEVEL, attack = 70, hold = 10, decay = 130 },
    { shape = synth.AHD, dest = synth.PITCH, amount = 18, attack = 80, decay = 130 },
  },
}
