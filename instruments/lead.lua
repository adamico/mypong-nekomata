-- The Music's lead: a mellow, singing triangle for the chorus.
-- Instrument file written by the nekomata instrument editor.
-- Hand edits that aren't plain data are lost when the editor saves.
return {
  freq = 659.26,
  volume = 0.14,
  reverb = 0.25,
  delay_send = 0.25,
  parts = {
    {
      model = synth.VA,
      harmonics = 0.5,
      timbre = 0,
      morph = 0,
      detune = -4,
      filter = synth.HIGHPASS,
      cutoff = 0.35,
      resonance = 0,
      amp = 1,
      pan = -0.35,
      aux = 1,
      mods = {
        { shape = synth.ADSR, dest = synth.LEVEL, amount = 1, attack = 12, decay = 260, sustain = 0.6, release = 140 },
        { lfo = synth.LFO_SINE, rate = 5.5, dest = synth.PITCH, amount = 0.12 },
      },
    },
    {
      model = synth.VA,
      harmonics = 0.5,
      timbre = 0.3,
      morph = 0.45,
      detune = 5,
      filter = synth.LOWPASS,
      cutoff = 0.72,
      resonance = 0,
      amp = 0.45,
      pan = 0.35,
      aux = 0,
      mods = {
        { shape = synth.ADSR, dest = synth.LEVEL, amount = 1, attack = 20, decay = 260, sustain = 0.6, release = 160 },
      },
    },
  },
}
