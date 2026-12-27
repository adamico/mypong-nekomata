-- Pong and air hockey: a piece popping up onto the table.
return {
  freq = 260,
  volume = 0.42,
  parts = {
    { model = synth.FM2, timbre = 0.08, decay = 110, slide = 12, slide_ms = 60 },
    { model = synth.MODAL, harmonics = 0.2, timbre = 0.15, morph = 0.2, transpose = 12, delay = 60, amp = 0.6 },
  },
}
