-- Tennis and air hockey: the Ball sinking into something soft.
return {
  freq = 110,
  volume = 0.54,
  parts = {
    { model = synth.FM2, timbre = 0, attack = 8, decay = 230, slide = -7, slide_ms = 200 },
    { model = synth.FILTERED_NOISE, harmonics = 0, timbre = 1, morph = 0.1, pin = 350, amp = 1.2, attack = 5, decay = 150 },
  },
}
