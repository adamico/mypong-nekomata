-- The Music's snare: tight and thin, so a Smash stays the heaviest hit.
-- Instrument file written by the nekomata instrument editor.
-- Hand edits that aren't plain data are lost when the editor saves.
return {
  model = synth.SNARE,
  harmonics = 0.75,
  timbre = 0.4,
  morph = 0.3,
  freq = 210,
  volume = 0.25,
  reverb = 0.08,
  pin = 210,
  filter = synth.HIGHPASS,
  cutoff = 0.6,
  resonance = 0,
  amp = 1,
  aux = 1,
}
