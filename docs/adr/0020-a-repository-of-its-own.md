# The Nekomata version has a repository of its own

This version lives here, and the Omarchy version stays in `adamico/omarchy-mypong-game`, still installable from Game Vibes but frozen: it only gets fixes for something broken. Developing both would mean writing every rule twice, and replacing that one would end the Game Vibes install, which needs its `index.html`.

## Consequences

- ADRs 0002 to 0014 came from there with their numbers, so the gaps are records that only concerned that version. 0009 and 0014 were rewritten for Nekomata.
- 0015, the Session's record, was written here: that repository's issue 7 cites it but never had it on GitHub.
- Highscores and what the Adaptive CPU level learnt don't carry over: Game Vibes' browser holds them.
