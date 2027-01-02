-- Pong: a sonar's ping, and its echo.
return {
  freq = 1318.5,
  volume = 0.22,
  parts = {
    { model = synth.FM2, timbre = 0, hold = 20, decay = 230 },
    { model = synth.FM2, timbre = 0, delay = 280, hold = 20, decay = 330, amp = 0.5 },
  },
}
