-- The Music's chord stab, short and thin. A song's HAR picks the chord.
-- Instrument file written by the nekomata instrument editor.
-- Hand edits that aren't plain data are lost when the editor saves.
return {
  model = synth.CHORDS,
  harmonics = 0.4,
  timbre = 0.45,
  morph = 0.2,
  freq = 329.63,
  volume = 0.27,
  reverb = 0.25,
  delay_send = 0.15,
  filter = synth.HIGHPASS,
  cutoff = 0.5,
  resonance = 0,
  amp = 1,
  aux = 0,
  mods = {
    { shape = synth.AHD, dest = synth.LEVEL, amount = 1, attack = 4, hold = 40, decay = 130 },
  },
}
