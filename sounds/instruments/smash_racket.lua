-- Tennis: the crack of the strings over a deep pop.
return {
  freq = 150,
  volume = 0.88,
  parts = {
    { model = synth.FM2, timbre = 0.35, decay = 190, slide = -12, slide_ms = 120 },
    { model = synth.FILTERED_NOISE, harmonics = 0.5, timbre = 1, morph = 0.3, pin = 2600, amp = 1.6, decay = 70 },
  },
}
