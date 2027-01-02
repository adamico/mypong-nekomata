-- Pong: a small light trilling between two high notes, and fading.
return {
  freq = 1141,
  volume = 0.21,
  parts = {
    {
      model = synth.FM2, timbre = 0.05,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, attack = 20, hold = 120, decay = 330 },
        { lfo = synth.LFO_SQUARE, rate = 11, dest = synth.PITCH, amount = 2.5 },
      },
    },
  },
}
