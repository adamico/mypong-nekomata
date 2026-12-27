-- Air hockey: the puck dropping into the goal and rattling down.
return {
  freq = 95,
  volume = 0.87,
  parts = {
    { model = synth.BASS_DRUM, harmonics = 0.5, timbre = 0.5, morph = 0.45, transpose = -7 },
    {
      model = synth.MODAL,
      harmonics = 0.15,
      timbre = 0.15,
      morph = 0.5,
      transpose = 12,
      delay = 110,
      amp = 0.7,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, hold = 80, decay = 420 },
        { lfo = synth.LFO_SQUARE, rate = 13, dest = synth.LEVEL, amount = 0.95 },
      },
    },
  },
}
