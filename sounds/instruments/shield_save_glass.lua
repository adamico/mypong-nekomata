-- Air hockey: the Ball ringing off a thick pane of glass.
return {
  freq = 415.3,
  volume = 0.4,
  parts = {
    { model = synth.MODAL, harmonics = 0.55, timbre = 0.4, morph = 0.42 },
    { model = synth.FM2, timbre = 0.1, transpose = -24, amp = 0.35, hold = 20, decay = 140, slide = -7 },
  },
}
