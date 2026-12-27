-- Pong and air hockey: a low buzz that shakes and sinks.
return {
  model = synth.VA,
  timbre = 0.5,
  morph = 1,
  amp = 3,
  freq = 98,
  volume = 0.28,
  mods = {
    { shape = synth.AHD, dest = synth.LEVEL, hold = 220, decay = 160 },
    { lfo = synth.LFO_SQUARE, rate = 18, dest = synth.PITCH, amount = 2.5 },
    { shape = synth.AHD, dest = synth.PITCH, amount = -7, attack = 380, hold = synth.FOREVER },
  },
}
