# Notes for Claude Code

- Engine: **Godot 4.8**, GDScript, typed where practical. Tabs for indentation.
- Simulation lives in `scripts/factory/factory_sim.gd` (autoload `Factory`). It must stay
  pure data — no nodes, no meshes. Visuals go in `factory_view.gd`.
- Machine and item definitions are data (`MACHINES`, `ITEMS`, `RECIPES`). Add new
  content there first, then a visual in `factory_view.gd`.
- Grid: `Vector2i` cells, `Factory.CELL` meters wide. Direction index 0..3 = N, E, S, W (north = −Z).
- Prefer building scenes in code or small `.tscn` files; keep `.tscn` diffs readable.
- Headless check: `godot --headless --path . --quit` (should print no errors).
- Sim test: `godot --headless --path . -s res://tests/test_factory.gd`.
- Asset budget: total export < 2 GB, aim < 800 MB. 1K textures by default.
