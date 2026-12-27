-- Pong: a blip running up a chord in one breath.
return {
  model = synth.VA,
  timbre = 0.25,
  morph = 1,
  filter = synth.HIGHPASS,
  cutoff = 0.3,
  amp = 3,
  freq = 1046.5,
  volume = 0.45,
  mods = {
    { shape = synth.AHD, dest = synth.LEVEL, hold = 200, decay = 260 },
    { shape = synth.AHD, dest = synth.PITCH, amount = -5, hold = 60, decay = 0 },
    { shape = synth.AHD, dest = synth.PITCH, amount = -3, hold = 120, decay = 0 },
    { shape = synth.AHD, dest = synth.PITCH, amount = -4, hold = 180, decay = 0 },
  },
}
