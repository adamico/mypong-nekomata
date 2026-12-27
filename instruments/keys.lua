-- The title theme's keys: the hook's knock on wood, struck softly and left to ring.
-- Instrument file written by the nekomata instrument editor.
-- Hand edits that aren't plain data are lost when the editor saves.
return {
  freq = 659.26,
  volume = 0.15,
  reverb = 0.4,
  delay_send = 0.35,
  parts = {
    {
      model = synth.FM2,
      harmonics = 0.47,
      timbre = 0.08,
      morph = 0.5,
      amp = 1,
      aux = 0,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, amount = 1, attack = 4, hold = 40, decay = 950 },
        { shape = synth.DRUM, dest = synth.TIMBRE, amount = 0.2, attack = 0, hold = 0, decay = 120 },
      },
    },
    {
      model = synth.FM2,
      harmonics = 0.23,
      timbre = 0,
      morph = 0.5,
      transpose = 12,
      amp = 0.2,
      aux = 0,
      mods = {
        { shape = synth.DRUM, dest = synth.LEVEL, amount = 1, attack = 2, hold = 0, decay = 300 },
      },
    },
  },
}
