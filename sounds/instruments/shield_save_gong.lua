-- Air hockey: the Ball ringing off a sheet of metal.
return {
  freq = 220,
  volume = 0.5,
  parts = {
    { model = synth.MODAL, harmonics = 0.6, timbre = 0.5, morph = 0.5 },
    { model = synth.FM2, timbre = 0.1, decay = 160, slide = -5 },
  },
}
