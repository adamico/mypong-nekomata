-- Tennis: a quicker, thinner cut, high up.
return {
  model = synth.FILTERED_NOISE,
  harmonics = 0.8,
  timbre = 1,
  morph = 0.3,
  amp = 1.3,
  freq = 2600,
  volume = 0.85,
  mods = {
    { shape = synth.AHD, dest = synth.LEVEL, attack = 25, decay = 75 },
    { shape = synth.AHD, dest = synth.PITCH, amount = -12, attack = 100, hold = synth.FOREVER },
  },
}
