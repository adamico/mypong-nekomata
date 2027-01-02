-- Air hockey: the rink's organ cheering, two short chords and a long one a fourth up.
return {
  freq = 392,
  volume = 0.47,
  parts = {
    {
      model = synth.CHORDS, harmonics = 1, timbre = 0.25, morph = 0.05, transpose = -5,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, attack = 3, hold = 185, decay = 20 },
        { lfo = synth.LFO_SQUARE, rate = 9, dest = synth.LEVEL, amount = 1 },
      },
    },
    { model = synth.CHORDS, harmonics = 1, timbre = 0.25, morph = 0.05, delay = 222, attack = 5, hold = 330, decay = 330 },
  },
}
