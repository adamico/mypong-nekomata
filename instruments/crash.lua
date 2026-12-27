-- The Music's crash, where a section starts.
-- Instrument file written by the nekomata instrument editor.
-- Hand edits that aren't plain data are lost when the editor saves.
return {
  freq = 1600,
  volume = 0.24,
  reverb = 0.2,
  parts = {
    {
      model = synth.HI_HAT,
      harmonics = 0.9,
      timbre = 0.85,
      morph = 0.95,
      pin = 1600,
      filter = synth.HIGHPASS,
      cutoff = 0.86,
      resonance = 0,
      amp = 1,
      aux = 0,
    },
    {
      model = synth.FILTERED_NOISE,
      harmonics = 0.9,
      timbre = 1,
      morph = 0.05,
      pin = 4500,
      amp = 0.35,
      aux = 0,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, amount = 1, attack = 1, hold = 0, decay = 1500 },
      },
    },
  },
}
