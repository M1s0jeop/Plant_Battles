# Rose abilities, version 1 (before the rework)

Thorn Slash, Rose Thorn and Crimson Waltz as they were on 2026-12-24, together with the other files that were changed for them (`PomegranateCloneHandler`, `PomegranateCloneMimic`, `AbilityMenu`, `HUDClient`, `default.project.json`).
To go back: copy the files over the ones in `src/` (same names) and into the same scripts in Studio, and remove `RoseRules`, `RoseCombat`, `RoseMoves`, `RoseFXClient` and the `RoseFX` remote.
`BiomeMobs` and `RivalBots` also got one small check each (they ignore a hero with the `RoseVeil` attribute). They are not in this backup; without the new rose the checks simply do nothing.
Careful with `default.project.json`: only take the `RoseFX` entry out of the current one if other things were added to it since.
