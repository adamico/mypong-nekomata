-- Air hockey: the goal horn, like the Miss's buzzer but in a major third, jumping up a fourth.
return {
  freq = 220,
  volume = 0.27,
  parts = {
    {
      model = synth.VA, timbre = 0.6, morph = 1, amp = 3,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, hold = 330, decay = 90 },
        { shape = synth.AHD, dest = synth.PITCH, amount = -5, hold = 110, decay = 0 },
      },
    },
    {
      model = synth.VA, timbre = 0, morph = 0.48, transpose = 4, amp = 2.4,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, hold = 330, decay = 90 },
        { shape = synth.AHD, dest = synth.PITCH, amount = -5, hold = 110, decay = 0 },
      },
    },
  },
}
