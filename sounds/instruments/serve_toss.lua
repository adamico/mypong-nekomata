-- Pong and tennis: the Ball bounced once, then sent off.
return {
  freq = 440,
  volume = 0.25,
  parts = {
    { model = synth.FM2, timbre = 0.1, transpose = -12, decay = 70, slide = -5 },
    { model = synth.VA, morph = 1, delay = 130, amp = 3, hold = 35, decay = 70 },
  },
}
