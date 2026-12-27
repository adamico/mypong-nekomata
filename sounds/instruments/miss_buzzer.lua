-- Air hockey: the scoreboard's buzzer.
return {
  freq = 146.83,
  volume = 0.29,
  parts = {
    { model = synth.VA, timbre = 0.6, morph = 1, amp = 3, hold = 330, decay = 50 },
    { model = synth.VA, timbre = 0, morph = 0.48, transpose = 6, amp = 2.4, hold = 330, decay = 50 },
  },
}
