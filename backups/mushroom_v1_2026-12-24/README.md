# Mushroom abilities, version 1 (before the rework)

Spore Guillotine (one press, damage), Mushroom Cloud and Puff Mine as they were on 2026-12-24, together with the other files the update touches.
To go back: copy the files over the ones in `src/` (same names) and into the same scripts in Studio, and remove `MushRules`, `MushMoves`, `MushFXClient` and the `MushFX` remote.
Careful with `default.project.json`: only take the `MushFX` entry out of the current one if other things were added to it since.
