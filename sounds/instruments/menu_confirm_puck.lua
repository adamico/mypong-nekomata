-- Air hockey: a puck let go up the table, and the rim it rings.
return {
  freq = 330,
  volume = 0.42,
  parts = {
    { model = synth.FM2, timbre = 0.08, decay = 120, slide = 12, slide_ms = 70 },
    { model = synth.MODAL, harmonics = 0.2, timbre = 0.2, morph = 0.2, transpose = 12, delay = 70, amp = 0.7 },
  },
}
