-- Air hockey: a mallet stopping the puck dead, a short plastic thud.
return {
  freq = 170,
  volume = 0.65,
  parts = {
    { model = synth.FM2, timbre = 0.12, decay = 80, slide = -5, slide_ms = 40 },
    { model = synth.FILTERED_NOISE, harmonics = 0, timbre = 1, morph = 0.2, pin = 900, amp = 1, decay = 25 },
  },
}
