-- Pong and tennis: a wooden knock, then a round blip a fifth below.
return {
  freq = 440,
  volume = 0.5,
  parts = {
    { model = synth.MODAL, harmonics = 0.1, timbre = 0.2, morph = 0.15, amp = 1.4 },
    { model = synth.VA, timbre = 0, morph = 0, aux = 1, transpose = -7, delay = 60, hold = 30, decay = 90, amp = 0.9 },
  },
}
