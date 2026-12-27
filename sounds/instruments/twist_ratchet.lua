-- Pong: a dry electronic click, like a dial turned one notch.
return {
  model = synth.VA,
  timbre = 0.25,
  morph = 1,
  filter = synth.HIGHPASS,
  cutoff = 0.3,
  amp = 3,
  freq = 520,
  volume = 0.64,
  hold = 8,
  decay = 14,
}
