# Admin Panel — model files

Three ready-to-insert Roblox model files, one per UI look. Each is a complete,
self-contained build of the admin panel: shared modules, the server service (with
every command re-implemented by hand), and the client controller. They open on the
**H** key and list every command grouped into feature categories, with dropdowns for
picking players / events / brainroty / mutations / traits / lucky blocks and so on.

| File | UI |
| --- | --- |
| `AdminPanel-1-WindUI.rbxm` | WindUI |
| `AdminPanel-2-Cascade.rbxm` | Cascade (frosted-glass blur look) |
| `AdminPanel-3-Obsidian.rbxm` | Obsidian (custom flat look) |

## Installing

Drag a file into Roblox Studio, or right-click a service in Explorer and choose
**Insert from File…**, then move the three top-level objects to:

- `AdminPanelShared` folder → **ReplicatedStorage**
- `CustomAdminPanelService` → **ServerScriptService** (inside a `Services` folder if
  you use the game's loader, otherwise anywhere under ServerScriptService)
- `AdminPanelController` → **StarterPlayer › StarterPlayerScripts**

Set who can open it in `ReplicatedStorage.AdminPanelShared.AdminPanelConfig`
(`AdminIds` / `AdminNames`). The place owner always has access.

## Rebuilding

```bash
python3 tools/build_rbxm.py   # regenerates all three files in models/
```

The builder packs the sources from `src/` (variant 3) and `variants/` (variants 1–2),
stripping comments on the way in.
