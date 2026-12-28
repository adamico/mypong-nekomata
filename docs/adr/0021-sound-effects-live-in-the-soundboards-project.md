# Sound effects live in the soundboard's project

The soundboard is a Nekomata project of its own, and it has to play the very instruments the game plays. A project only sees files under its own root, so the instruments, the picks and the code that plays them live in `sounds/`, which is both the soundboard's root and a folder of the game's. The game asks for `sounds.effects`, the soundboard for `effects`, and `sounds/effects.lua` finds its neighbours from the name it was asked for by.

We tried the other ways on Nekomata 4.0.0:

- **A link to the game's `instruments/` in the soundboard's folder** runs, but an export leaves the linked files out, and Windows needs special rights to make links.
- **A second script beside `main.lua`** runs too, but its export starts the game: the game's `main.lua` takes the script's place in the bundle.
- **Copies** can drift apart.

`export_exclude`, in `main.lua`, leaves the soundboard's own files out of the game's builds, which carry only what the game plays. Instruments for the Music don't belong here: they go in the game's own `instruments/`.
