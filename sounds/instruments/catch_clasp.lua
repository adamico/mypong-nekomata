-- Air hockey: a magnet snapping onto metal, with a small falling thud.
return {
  freq = 294,
  volume = 0.5,
  parts = {
    { model = synth.MODAL, harmonics = 0.35, timbre = 0.3, morph = 0.15, pin = 900 },
    { model = synth.FM2, timbre = 0.1, transpose = -12, hold = 10, decay = 120, slide = -7, slide_ms = 80 },
  },
}
