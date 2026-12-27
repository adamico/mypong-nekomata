-- Tennis: air tearing for a moment, then a sharp high crack.
return {
  freq = 220,
  volume = 1,
  parts = {
    {
      model = synth.FILTERED_NOISE,
      harmonics = 0.5,
      timbre = 1,
      morph = 0.55,
      pin = 900,
      amp = 2,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, attack = 55, decay = 40 },
        { shape = synth.AHD, dest = synth.PITCH, amount = 24, attack = 60, decay = 60 },
      },
    },
    { model = synth.SNARE, harmonics = 0.55, timbre = 0.8, morph = 0.35, transpose = 12, delay = 50, amp = 1.5 },
  },
}
