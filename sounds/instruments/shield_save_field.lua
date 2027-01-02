-- Pong: a wall of energy lighting up where it's hit, and dying down.
return {
  freq = 440,
  volume = 0.3,
  parts = {
    {
      model = synth.PHASE_DISTORTION, harmonics = 0.5, timbre = 0.05, morph = 0.5,
      filter = synth.HIGHPASS, cutoff = 0.45,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, hold = 60, decay = 380 },
        { shape = synth.AHD, dest = synth.TIMBRE, amount = 0.9, decay = 350 },
        { shape = synth.AHD, dest = synth.PITCH, amount = 12, decay = 120 },
      },
    },
    {
      model = synth.FILTERED_NOISE, timbre = 1, harmonics = 0.5, morph = 0.4, transpose = 30, decay = 250, amp = 0.8,
    },
  },
}
