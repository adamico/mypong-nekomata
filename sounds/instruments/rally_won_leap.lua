-- Pong: a square leaping up a fifth, then to the octave.
return {
  model = synth.VA,
  morph = 1,
  amp = 3,
  freq = 1046.5,
  volume = 0.3,
  mods = {
    { shape = synth.AHD, dest = synth.LEVEL, hold = 220, decay = 200 },
    { shape = synth.AHD, dest = synth.PITCH, amount = -7, hold = 70, decay = 0 },
    { shape = synth.AHD, dest = synth.PITCH, amount = -5, hold = 140, decay = 0 },
  },
}
