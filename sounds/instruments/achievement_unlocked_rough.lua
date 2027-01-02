-- A rough one until the author picks (#55): two bells, the second a sixth up.
return {
  freq = 783.99,
  volume = 0.4,
  parts = {
    { model = synth.SIX_OP, dx7 = "bell", harmonics = 0.7 },
    { model = synth.SIX_OP, dx7 = "bell", harmonics = 0.7, transpose = 9, delay = 110 },
  },
}
