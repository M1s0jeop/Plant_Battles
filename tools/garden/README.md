# Gardens

- `GardenProps.luau`, `Build.luau`: the shapes (gate, beds, fence, path, sign, wild patches, presents). In the place file under `ServerStorage.GardenKit`; the finished meshes are in `ReplicatedStorage.GardenAssets` (only in the place file).
- `src/shared/GardenPlots.luau`: sizes, places, prices, and how a garden is put together. After changing it, delete `Front`, `Row_1` and `Back` in every `Workspace.Map.Gardens.Garden_N` and call `GardenPlots.build(plot, N, 1)`.
- Small plants of the map that stood inside the garden areas were cut out of nine `Merged/Plants_x_y` meshes. Building the ground plants again brings them back.
