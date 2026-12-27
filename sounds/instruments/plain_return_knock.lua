-- Pong and tennis: a wooden knock over a round blip, an octave lower.
return {
  freq = 330,
  volume = 0.63,
  parts = {
    { model = synth.VA, timbre = 0, morph = 0, aux = 1, transpose = -12, hold = 10, decay = 70 },
    { model = synth.MODAL, harmonics = 0.1, timbre = 0.25, morph = 0.1, pin = 1100, amp = 1.6 },
  },
}
