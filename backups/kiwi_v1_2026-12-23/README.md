# Kiwi abilities before the overhaul of 2026-12-23
The old versions of the changed scripts: Kiwi Disengage, Kiwi Toss (a thrown kiwi) and Kiwi Orbit (popped by basic hits, healed 20 HP).

Also changed by the overhaul, with their old versions here:
- All handlers that shoot something (tomato, cherries, melon seeds, pomegranate, boomerang, peel, cannon, rubies, petals, onion, walnut, banana, acid), RivalBots and BossBrain: they ask `KiwiGuard` whether a circling kiwi is in the way.
- BananaMoves, PomMoves, TrapMoves and their clients: a picture for "blocked by a kiwi".
- FlytrapSentryHandler: bites the kiwi ball but does not eat it.
- CombatCoreHandler: basic hits reach the kiwi ball at its skin and send it where the player looks.
- PomegranateCloneHandler, PomegranateCloneMimic: the shadow clone copies the new abilities.
- AbilityMenu: names, descriptions, cooldown. PlantUIKit: only the icon id of kiwi_orbit (old picture: `kiwi_orbit_icon.png`, id 86960033004530).

To go back: restore these files in the project and in Studio, delete KiwiRules, KiwiMoves, KiwiGuard and KiwiFXClient,
and restore `default.project.json` (remotes KiwiSplat and KiwiPopHeal instead of KiwiFX in `ReplicatedStorage.Abilities`).
