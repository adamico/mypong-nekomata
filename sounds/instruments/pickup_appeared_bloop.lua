-- Air hockey: a big bubble coming up through the table and popping.
return {
  freq = 330,
  volume = 0.3,
  parts = {
    { model = synth.FM2, timbre = 0.08, attack = 10, hold = 90, decay = 50, slide = 24, slide_ms = 150 },
    { model = synth.MODAL, harmonics = 0.3, timbre = 0.1, morph = 0.2, transpose = 24, delay = 150, amp = 1.6 },
  },
}
