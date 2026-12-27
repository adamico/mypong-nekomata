-- The Music's bass: a round pluck whose bite opens only on the attack, under the Sound effects.
-- Instrument file written by the nekomata instrument editor.
-- Hand edits that aren't plain data are lost when the editor saves.
return {
  freq = 82.41,
  volume = 0.27,
  parts = {
    {
      model = synth.VA_VCF,
      harmonics = 0.42,
      timbre = 0.24,
      morph = 0.1,
      amp = 1,
      aux = 0,
      mods = {
        { shape = synth.ADSR, dest = synth.LEVEL, amount = 1, attack = 2, decay = 220, sustain = 0.55, release = 45 },
        { shape = synth.DRUM, dest = synth.TIMBRE, amount = 0.2, attack = 1, hold = 0, decay = 90 },
      },
    },
    {
      model = synth.FM2,
      harmonics = 0.23,
      timbre = 0,
      morph = 0.5,
      amp = 0.6,
      aux = 0,
      mods = {
        { shape = synth.ADSR, dest = synth.LEVEL, amount = 1, attack = 3, decay = 250, sustain = 0.6, release = 45 },
      },
    },
  },
}
