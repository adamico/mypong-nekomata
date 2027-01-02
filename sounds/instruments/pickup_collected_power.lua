-- Pong: a wobbling blip that shoots up two octaves.
return {
  freq = 1318.5,
  volume = 0.3,
  parts = {
    {
      model = synth.VA, timbre = 0, morph = 0, aux = 1,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, hold = 260, decay = 140 },
        { shape = synth.AHD, dest = synth.PITCH, amount = -24, decay = 260 },
        { lfo = synth.LFO_SQUARE, rate = 24, dest = synth.PITCH, amount = 2.5 },
      },
    },
  },
}
