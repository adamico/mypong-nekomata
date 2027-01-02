# A Session runs the rules, and knows nothing else

One module, the Session, runs every rule of a run of play, from the Opening to the end of a Match. It's built with a kind, who plays each side and a source of random numbers. It has one step: both players' inputs and a duration go in, and a list of events comes out. It owns the Balls in play, the Paddles, the Match, the Rally, the Court, the side to serve to, the Backdrop pattern choice and a Smash's hitstop. In the Omarchy version these rules sat between the drawing and the sounds, sequenced through globals, so nothing could play a Match without the page. Its issue 7 designed the Session; it was first built here.

## Considered Options

- **The CPU opponent inside the Session.** It's shown the Balls, the Paddles and the Rally, and returns an input like a player's, so the Session needn't know who made one. Recorded and scripted inputs come in the same way.
- **Callbacks, or sounds and looks played from the rules.** A list of events can be compared with a recording, and Attract mode can stay silent without the rules knowing.

## Consequences

- The order of work within a step, and of the random numbers drawn, follows the Omarchy version's `play.js`, or a seed would play another Match (ADR-0023). A Serve's Backdrop pattern is picked as the Ball starts to wait, and its angle when it's served.
- In a Smash's hitstop the inputs go unread. Whoever plays a CPU side mustn't ask it for one while `session.hitstop` is above 0: it would draw random numbers the Omarchy version didn't.
- A Ball leaving the Court is reported as an Ace, a Miss or, with another still in play, a Lost Ball (ADR-0024), not also as the Court's own `left`.
- After `finished` a Session does nothing. How long its result shows is up to the scene.
