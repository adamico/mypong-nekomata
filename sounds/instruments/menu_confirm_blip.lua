-- Pong: the square blip, jumping up a fifth.
return {
  model = synth.VA,
  morph = 1,
  amp = 3,
  freq = 880,
  volume = 0.2,
  mods = {
    { shape = synth.AHD, dest = synth.LEVEL, hold = 110, decay = 90 },
    { shape = synth.AHD, dest = synth.PITCH, amount = -7, hold = 55, decay = 0 },
  },
}
