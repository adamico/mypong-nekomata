-- Pong: the square blip, falling a fifth.
return {
  model = synth.VA,
  morph = 1,
  amp = 3,
  freq = 392,
  volume = 0.2,
  mods = {
    { shape = synth.AHD, dest = synth.LEVEL, hold = 95, decay = 60 },
    { shape = synth.AHD, dest = synth.PITCH, amount = 7, hold = 50, decay = 0 },
  },
}
