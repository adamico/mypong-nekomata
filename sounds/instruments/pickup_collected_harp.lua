-- Tennis: two strings plucked upwards, bright and open.
return {
  freq = 329.63,
  volume = 0.24,
  parts = {
    { model = synth.STRING, harmonics = 0.27, timbre = 0.85, morph = 0.75, hold = 60, decay = 400, amp = 2 },
    { model = synth.STRING, harmonics = 0.27, timbre = 0.85, morph = 0.8, transpose = 19, delay = 70, hold = 100, decay = 500, amp = 2 },
  },
}
