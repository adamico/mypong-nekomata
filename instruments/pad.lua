-- The Music's pad for the quiet middle. A song's HAR picks the chord.
-- Instrument file written by the nekomata instrument editor.
-- Hand edits that aren't plain data are lost when the editor saves.
return {
  model = synth.CHORDS,
  harmonics = 0.4,
  timbre = 0.4,
  morph = 0.42,
  freq = 164.81,
  volume = 0.11,
  reverb = 0.5,
  filter = synth.LOWPASS,
  cutoff = 0.66,
  resonance = 0,
  amp = 1,
  aux = 0,
  mods = {
    { shape = synth.ADSR, dest = synth.LEVEL, amount = 1, attack = 350, decay = 400, sustain = 0.8, release = 700 },
    { lfo = synth.LFO_SINE, sync = synth.SYNC_2_1, dest = synth.CUTOFF, amount = 0.05 },
  },
}
