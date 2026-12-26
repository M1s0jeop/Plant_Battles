# The original map (before the redesign of 2026-12-22)

`OldMap_2026-12-22.rbxm` is the complete map as a Roblox model: 14,760 objects, only plain parts and wedges, no meshes. It was compared byte for byte with the copy in the game before that one was deleted on 2026-12-25. Git ignores .rbxm files, so it exists only on this computer: copy it somewhere else too if it matters.

## Putting it back
1. In Studio, right-click ServerStorage > Insert from File, and choose the .rbxm.
2. Move `Workspace.Map` out of the way (keep it!), then move `Map` and the two `SpawnLocation`s from the folder to Workspace.
3. Move what is in its `Lighting` folder to Lighting, in place of what is there.
4. The scripts have changed since: heights, zones, pollen, hives, flooding and creature homes belong to the new map. The scripts from before are in git: commit `7a6f366`.
Roblox's own version history also has it: place version 408 (File > Version History on the web), as long as Roblox keeps it.

## What was where (x left/right, z down in 02_from_above)
| Area | Centre | Parts |
|---|---|---|
| Six gardens, plaza with fountain and two stalls | 0, 217 | 596 + gardens |
| River with wooden bridge | 39, 65 | 81 |
| Round stone arena with pillars | 0, 0 | 126 |
| Dark Whispering Woods (purple, west) | -295, -50 | 652 |
| Sapphire Crystal Glade (snow, east) | 276, -72 | 813 |
| Dark Forge Ruins with the Warlock Cathedral (north) | 0, -290 | 125 |
| Fungal Hollow (north-west), Glacier Basin (north-east), Verdant Bog (south-west), Sunstone Desert (south-east) | corners | 846, 970, 719, 818 |

What you liked about it: the way the areas blend into each other, one low-poly look, flat and easy to fight on.
