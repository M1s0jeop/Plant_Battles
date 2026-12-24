# Sunflower abilities before the overhaul of 2026-12-23
The old versions of the changed scripts: Sunflower Beam, Sunny Bloom (three healing orbs) and Sunflare Flash (thrown flash grenade).
BiomeMobs, BossBrain, MobSpawnerHandler and RivalBots only got the line that lets a dazed creature stagger around (search for `Dazed`).

Also changed by the overhaul, with their old versions here:
- CannonHandler/Client, CoconutShieldHandler/Client, FlytrapHandler/Client: refuse to start while you are a sunflower (`SunForm`).
- CombatCoreHandler/Client: no basic hits during `SunForm`.
- CursorManager: hides the mouse icon while `Scoped`.
- CombatGrowthTracker: rewards go to whoever hit last (`LastHitByUserId`), so long-range kills count.
- PomegranateCloneHandler, PomegranateCloneMimic: the shadow clone copies the new abilities.
- TrapMoves: only exports its helpers (`M.bits`).
- AbilityMenu: descriptions and the beam's cooldown.

Not copied: PlantUIKit. Only two icon ids changed there; the old ones were 133093707886854 (orbs) and 97504001217445 (flash).

To go back: restore these files in the project and in Studio, delete SunRules, SunMoves, SunClient, SunflowerSpinHandler and SunflowerSpinClient,
and restore `default.project.json` (remotes SunflowerOrbs, FlashThrow, FlashDetonate in `ReplicatedStorage.Abilities`).
