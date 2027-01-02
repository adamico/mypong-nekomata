-- Pong: an arcade machine's extra life, four notes skipping up, down and up, the last one ringing in two voices.
return {
  freq = 1174.66,
  volume = 0.3,
  parts = {
    {
      model = synth.VA, timbre = 0.25, morph = 1, amp = 2,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, hold = 420, decay = 380 },
        { shape = synth.AHD, dest = synth.PITCH, amount = -7, hold = 85, decay = 0 },
        { shape = synth.AHD, dest = synth.PITCH, amount = 3, hold = 170, decay = 0 },
        { shape = synth.AHD, dest = synth.PITCH, amount = -8, hold = 255, decay = 0 },
      },
    },
    {
      model = synth.VA, timbre = 0, morph = 0, aux = 1, transpose = -5, delay = 255,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, hold = 170, decay = 380 },
        { lfo = synth.LFO_SQUARE, rate = 12, dest = synth.LEVEL, amount = 0.6 },
      },
    },
  },
}
