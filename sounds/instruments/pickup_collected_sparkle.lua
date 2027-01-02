-- Air hockey: a prize machine's shower of tiny bells, over a round note jumping up a fifth.
return {
  freq = 659.26,
  volume = 0.28,
  parts = {
    {
      model = synth.PARTICLE, timbre = 0.7, harmonics = 0.45, morph = 0.95, transpose = 24,
      hold = 180, decay = 320, amp = 1.5,
    },
    {
      model = synth.FM2, timbre = 0.05, transpose = 7, amp = 0.6,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, hold = 120, decay = 240 },
        { shape = synth.AHD, dest = synth.PITCH, amount = -7, hold = 70, decay = 0 },
      },
    },
  },
}
