-- Air hockey: the mallet rattling on the table.
return {
  model = synth.MODAL,
  harmonics = 0.2,
  timbre = 0.15,
  morph = 0.7,
  amp = 1.3,
  freq = 150,
  volume = 0.93,
  mods = {
    { shape = synth.AHD, dest = synth.LEVEL, hold = 60, decay = 420 },
    { lfo = synth.LFO_SQUARE, rate = 24, dest = synth.LEVEL, amount = 0.95 },
  },
}
