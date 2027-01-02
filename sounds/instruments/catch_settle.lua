-- Pong: a round note sinking to rest, and trembling there.
return {
  freq = 246.94,
  volume = 0.4,
  parts = {
    {
      model = synth.FM2, harmonics = 0.47, timbre = 0.15,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, hold = 190, decay = 120 },
        { shape = synth.AHD, dest = synth.PITCH, amount = 14, decay = 110 },
        { lfo = synth.LFO_TRIANGLE, rate = 20, dest = synth.PITCH, amount = 0.6 },
      },
    },
  },
}
