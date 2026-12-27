-- Pong: a square climbing a major chord and holding the top.
return {
  freq = 1046.5,
  volume = 0.27,
  parts = {
    {
      model = synth.VA,
      morph = 1,
      amp = 3,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, hold = 700, decay = 500 },
        { shape = synth.AHD, dest = synth.PITCH, amount = -4, hold = 130, decay = 0 },
        { shape = synth.AHD, dest = synth.PITCH, amount = -3, hold = 260, decay = 0 },
        { shape = synth.AHD, dest = synth.PITCH, amount = -5, hold = 390, decay = 0 },
      },
    },
    {
      model = synth.VA,
      timbre = 0,
      morph = 0,
      aux = 1,
      transpose = -12,
      amp = 1.4,
      hold = 700,
      decay = 500,
    },
  },
}
