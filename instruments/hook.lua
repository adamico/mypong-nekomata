-- The Music's hook: a soft knock like a ball on wood, traded between left and right.
-- Instrument file written by the nekomata instrument editor.
-- Hand edits that aren't plain data are lost when the editor saves.
return {
  freq = 659.26,
  volume = 0.13,
  reverb = 0.12,
  delay_send = 0.3,
  parts = {
    {
      model = synth.FM2,
      harmonics = 0.47,
      timbre = 0.12,
      morph = 0.5,
      amp = 1,
      aux = 0,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, amount = 1, attack = 1, hold = 25, decay = 210 },
        { shape = synth.DRUM, dest = synth.TIMBRE, amount = 0.3, attack = 0, hold = 0, decay = 45 },
      },
    },
    {
      model = synth.FM2,
      harmonics = 0.23,
      timbre = 0,
      morph = 0.5,
      transpose = 12,
      amp = 0.25,
      aux = 0,
      mods = {
        { shape = synth.DRUM, dest = synth.LEVEL, amount = 1, attack = 1, hold = 0, decay = 90 },
      },
    },
  },
}
