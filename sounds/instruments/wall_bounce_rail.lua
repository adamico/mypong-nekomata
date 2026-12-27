-- Air hockey: the puck clacking off the table's rail.
return {
  freq = 430,
  volume = 0.95,
  parts = {
    { model = synth.MODAL, harmonics = 0.2, timbre = 0.15, morph = 0.2 },
    { model = synth.HI_HAT, harmonics = 0.9, timbre = 0.1, morph = 0, pin = 900, amp = 0.8 },
  },
}
