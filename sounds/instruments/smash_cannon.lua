-- Pong and tennis: a square falling two octaves onto a heavy thump.
return {
  freq = 440,
  volume = 0.52,
  parts = {
    { model = synth.VA, morph = 1, amp = 2.4, hold = 20, decay = 280, slide = -24, slide_ms = 200 },
    { model = synth.BASS_DRUM, harmonics = 0.7, timbre = 0.6, morph = 0.5, transpose = -36, amp = 1.2 },
  },
}
