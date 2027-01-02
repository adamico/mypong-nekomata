-- Tennis: a small bell, two notes up.
return {
  freq = 783.99,
  volume = 0.45,
  parts = {
    { model = synth.SIX_OP, dx7 = "bell", harmonics = 0.7 },
    { model = synth.SIX_OP, dx7 = "bell", harmonics = 0.7, transpose = 7, delay = 80 },
  },
}
