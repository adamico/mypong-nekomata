-- Air hockey: a magnet's two quick clacks, the second one home.
return {
  freq = 880,
  volume = 0.5,
  parts = {
    { model = synth.MODAL, harmonics = 0.5, timbre = 0.3, morph = 0.05 },
    { model = synth.MODAL, harmonics = 0.5, timbre = 0.25, morph = 0.2, transpose = -7, delay = 65 },
  },
}
