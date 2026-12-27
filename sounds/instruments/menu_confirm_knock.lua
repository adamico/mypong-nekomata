-- Pong and tennis: a wooden knock, then a round blip a fourth above.
return {
  freq = 587.33,
  volume = 0.5,
  parts = {
    { model = synth.MODAL, harmonics = 0.1, timbre = 0.3, morph = 0.15, amp = 1.4 },
    { model = synth.VA, timbre = 0, morph = 0, aux = 1, transpose = 5, delay = 60, hold = 30, decay = 140, amp = 0.7 },
  },
}
