-- The Music's bell: small and high, above the Sound effects' pitches.
-- Instrument file written by the nekomata instrument editor.
-- Hand edits that aren't plain data are lost when the editor saves.
return {
  model = synth.FM2,
  harmonics = 0.62,
  timbre = 0.18,
  morph = 0.5,
  freq = 1318.5,
  volume = 0.1,
  reverb = 0.3,
  delay_send = 0.45,
  amp = 1,
  aux = 0,
  mods = {
    { shape = synth.DRUM, dest = synth.LEVEL, amount = 1, attack = 1, hold = 0, decay = 260 },
    { shape = synth.DRUM, dest = synth.TIMBRE, amount = 0.2, attack = 0, hold = 0, decay = 80 },
  },
}
