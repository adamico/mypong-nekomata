-- Air hockey: plastic grazing plastic.
return {
  freq = 260,
  volume = 0.6,
  parts = {
    { model = synth.PARTICLE, harmonics = 0.3, timbre = 0.9, morph = 0.5, pin = 2400, amp = 2.5, decay = 110 },
    { model = synth.VA, timbre = 0, morph = 0, aux = 1, amp = 0.8, decay = 45, slide = -5 },
  },
}
