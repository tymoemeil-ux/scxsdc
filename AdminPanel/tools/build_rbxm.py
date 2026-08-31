import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

import rbxm
from strip_comments import strip_lua_comments


def load(path, keep_pragma=True):
    with open(os.path.join(ROOT, path), encoding="utf-8") as f:
        return strip_lua_comments(f.read(), keep_pragma=keep_pragma)


def module(name, path):
    inst = rbxm.Inst("ModuleScript", name)
    inst.set_source(load(path))
    return inst


def build_variant(ui_name, ui_lib_path, controller_path):
    shared = rbxm.Inst("Folder", "AdminPanelShared")
    shared.add(module("AdminPanelConfig", "src/shared/AdminPanelConfig.lua"))
    shared.add(module("AdminPanelRemotes", "src/shared/AdminPanelRemotes.lua"))
    shared.add(module("CommandCatalog", "src/shared/CommandCatalog.lua"))
    shared.add(module("CommandCategories", "src/shared/CommandCategories.lua"))
    shared.add(module(ui_name, ui_lib_path))

    service = rbxm.Inst("ModuleScript", "CustomAdminPanelService")
    service.set_source(load("src/server/CustomAdminPanelService/init.lua"))
    service.add(module("CommandHandlers", "src/server/CustomAdminPanelService/CommandHandlers.lua"))
    service.add(module("Helpers", "src/server/CustomAdminPanelService/Helpers.lua"))

    controller = rbxm.Inst("LocalScript", "AdminPanelController")
    controller.set_source(load(controller_path))

    return [shared, service, controller]


VARIANTS = {
    "1-WindUI": ("WindUI", "variants/windui/WindUI.lua", "variants/windui/AdminPanelController.client.lua"),
    "2-Cascade": ("Cascade", "variants/cascade/Cascade.lua", "variants/cascade/AdminPanelController.client.lua"),
    "3-Obsidian": ("Obsidian", "src/shared/Obsidian.lua", "src/client/AdminPanelController.client.lua"),
}


def main():
    out_dir = os.path.join(ROOT, "models")
    os.makedirs(out_dir, exist_ok=True)
    for key, (ui_name, lib, ctrl) in VARIANTS.items():
        roots = build_variant(ui_name, lib, ctrl)
        out_path = os.path.join(out_dir, f"AdminPanel-{key}.rbxm")
        size = rbxm.write_model(roots, out_path)
        info = rbxm.read_model(out_path)
        print(f"{key:12} -> {out_path}  ({size} bytes, {info['inst_count']} instances)")


if __name__ == "__main__":
    main()
