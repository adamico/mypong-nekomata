-- Tennis and air hockey: the referee's whistle, then the final horn.
return {
  freq = 220,
  volume = 0.9,
  parts = {
    {
      model = synth.FM2,
      timbre = 0.1,
      pin = 2300,
      amp = 0.6,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, attack = 10, hold = 260, decay = 60 },
        { lfo = synth.LFO_SINE, rate = 32, dest = synth.PITCH, amount = 0.8 },
      },
    },
    { model = synth.CHORDS, harmonics = 0.1, timbre = 0.4, morph = 0.3, delay = 380, attack = 20, hold = 420, decay = 300 },
  },
}
