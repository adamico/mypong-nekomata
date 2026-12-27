-- Tennis: the umpire's bell, two notes up.
return {
  freq = 659.26,
  volume = 0.6,
  parts = {
    { model = synth.SIX_OP, dx7 = "bell", harmonics = 0.7 },
    { model = synth.SIX_OP, dx7 = "bell", harmonics = 0.7, transpose = 5, delay = 130 },
  },
}
