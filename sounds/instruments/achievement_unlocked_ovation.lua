-- Tennis: the crowd clapping, over a warm chord that swells and fades with it.
return {
  freq = 392,
  volume = 0.66,
  parts = {
    {
      model = synth.PARTICLE, timbre = 0.8, aux = 1, filter = synth.BANDPASS, cutoff = 0.66, resonance = 0.25, amp = 7,
      mods = {
        { shape = synth.AHD, dest = synth.LEVEL, attack = 90, hold = 330, decay = 520 },
        { lfo = synth.LFO_RAMP_DOWN, rate = 11, dest = synth.LEVEL, amount = 0.7 },
      },
    },
    { model = synth.CHORDS, harmonics = 1, timbre = 0.3, morph = 0.3, attack = 110, hold = 260, decay = 520, amp = 1.1 },
  },
}
