-- Pong: a high warble going round and round.
return {
  model = synth.FM2,
  timbre = 0.15,
  freq = 620,
  volume = 0.43,
  mods = {
    { shape = synth.AHD, dest = synth.LEVEL, attack = 5, hold = 200, decay = 220 },
    { lfo = synth.LFO_SINE, rate = 9, dest = synth.PITCH, amount = 5 },
  },
}
