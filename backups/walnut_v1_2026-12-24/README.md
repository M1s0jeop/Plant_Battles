# Walnut abilities, version 1 (before the rework)

Walnut Wall, Walnut Helmet and Shellbreaker as they were on 2026-12-24, together with other files that might have been touched. In the end only these were changed besides the three abilities: `CombatCoreHandler`, `CannonHandler`, `PomegranateCloneHandler`, `PomegranateCloneMimic`, `AbilityMenu` and `HUDClient`; the other copies are simply identical to the current ones or were not part of this update.
To go back: copy the files over the ones in `src/` (same names) and into the same scripts in Studio, and remove `NutRules`, `NutMoves`, `NutFXClient`, `MapBreaker` and the `NutFX` remote.
Careful with `default.project.json`: only take the `NutFX` entry out of the current one if other things were added to it since.
