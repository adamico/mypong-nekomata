-- Pong: a springy boing, as the Ball is thrown back.
return {
  freq = 330,
  volume = 0.4,
  parts = {
    {
      model = synth.FM2, harmonics = 0.23,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, hold = 60, decay = 380 },
        { shape = synth.AHD, dest = synth.TIMBRE, amount = 0.5, decay = 300 },
        { lfo = synth.LFO_SINE, rate = 13, dest = synth.PITCH, amount = 5 },
      },
      timbre = 0.1,
    },
  },
}
