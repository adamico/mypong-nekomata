-- The Music's riser: noise that swells through a bar and stops on the next section.
-- Instrument file written by the nekomata instrument editor.
-- Hand edits that aren't plain data are lost when the editor saves.
return {
  model = synth.FILTERED_NOISE,
  harmonics = 0.7,
  timbre = 1,
  morph = 0.2,
  freq = 2500,
  volume = 0.2,
  reverb = 0.2,
  pin = 2500,
  amp = 1,
  aux = 0,
  mods = {
    { shape = synth.AHD, dest = synth.LEVEL, amount = 1, attack = 1540, hold = 0, decay = 40 },
    { shape = synth.AHD, dest = synth.PITCH, amount = 18, attack = 1540, hold = 0, decay = 40 },
  },
}
