#!/usr/bin/env python3
"""Parse Conch (CommandsService/Commands) + Cmdr (CmdrService/Commands/CustomCommands)
command modules and emit a Lua catalog table used by the admin panel."""
import re, os, json

HERE = os.path.dirname(os.path.abspath(__file__))
EXTRACTED = os.path.join(HERE, "..", "extracted")
CONCH_DIR = os.path.join(EXTRACTED, "XD/Services/CommandsService/Commands")
CMDR_DIR  = os.path.join(EXTRACTED, "XD/Services/CmdrService/Commands/CustomCommands")

def luaesc(s):
    if s is None: return ""
    return s.replace("\\","\\\\").replace('"','\\"').replace("\n"," ").replace("\r"," ").strip()

# ---------- Conch parsing ----------
def parse_conch(path):
    txt = open(path, encoding="utf-8", errors="replace").read()
    m = re.search(r'Conch\.register\(\s*"([^"]+)"', txt) or re.search(r"Conch\.register\(\s*'([^']+)'", txt)
    if not m:
        return None
    name = m.group(1)
    dm = re.search(r'description\s*=\s*"([^"]*)"', txt)
    desc = dm.group(1) if dm else ""
    # arguments: find blocks with kind = "argument"
    args = []
    # capture each argument table by scanning kind="argument" occurrences
    for am in re.finditer(r'kind\s*=\s*"argument"(.*?)(?=kind\s*=\s*"argument"|callback\s*=|\bend\b\s*,?\s*$)', txt, re.S):
        block = am.group(1)
        tm = re.search(r'type\s*=\s*"([^"]+)"', block)
        nm = re.search(r'name\s*=\s*"([^"]+)"', block)
        opt = re.search(r'optional\s*=\s*true', block) is not None
        adm = re.search(r'description\s*=\s*"([^"]*)"', block)
        if tm:
            args.append({
                "name": nm.group(1) if nm else (tm.group(1) if tm else "arg"),
                "type": tm.group(1),
                "optional": opt,
                "desc": adm.group(1) if adm else "",
            })
    return {"name": name, "desc": desc, "args": args, "system": "Conch", "file": os.path.basename(path)}

# ---------- Cmdr parsing ----------
def parse_cmdr(path):
    txt = open(path, encoding="utf-8", errors="replace").read()
    nm = re.search(r'Name\s*=\s*"([^"]+)"', txt)
    if not nm:
        return None
    name = nm.group(1)
    dm = re.search(r'Description\s*=\s*"([^"]*)"', txt)
    desc = dm.group(1) if dm else ""
    aliases = re.findall(r'Aliases\s*=\s*\{([^}]*)\}', txt)
    alias_list = []
    if aliases:
        alias_list = re.findall(r'"([^"]+)"', aliases[0])
    # Args: capture Type/Name/Optional per arg table
    args = []
    # split at Args = { ... } region roughly then find each { Type=... }
    args_region = re.search(r'Args\s*=\s*\{(.*)\}\s*;?\s*\}?\s*$', txt, re.S)
    scope = args_region.group(1) if args_region else txt
    for am in re.finditer(r'\{\s*(.*?)\}', scope, re.S):
        block = am.group(1)
        tm = re.search(r'Type\s*=\s*"([^"]+)"', block)
        anm = re.search(r'Name\s*=\s*"([^"]+)"', block)
        opt = re.search(r'Optional\s*=\s*true', block) is not None
        adm = re.search(r'Description\s*=\s*"([^"]*)"', block)
        if tm:
            args.append({
                "name": anm.group(1) if anm else tm.group(1),
                "type": tm.group(1),
                "optional": opt,
                "desc": adm.group(1) if adm else "",
            })
    return {"name": name, "desc": desc, "args": args, "aliases": alias_list, "system": "Cmdr", "file": os.path.basename(path)}

def collect():
    conch = []
    for f in sorted(os.listdir(CONCH_DIR)):
        if not f.endswith(".lua"): continue
        if f in ("ModuleScript.lua",): continue
        r = parse_conch(os.path.join(CONCH_DIR, f))
        if r: conch.append(r)
    cmdr = []
    for f in sorted(os.listdir(CMDR_DIR)):
        if not f.endswith(".lua"): continue
        if f.endswith("Server.lua"): continue  # server-side impl
        if f in ("TestNewScript.lua",): continue
        r = parse_cmdr(os.path.join(CMDR_DIR, f))
        if r: cmdr.append(r)
    return conch, cmdr

def emit_lua(conch, cmdr):
    # Dedupe by (EXACT name, system). Case matters: NukeBase and nukebase (and
    # GlobalAddSpins vs globaladdspins) are genuinely different commands with
    # different arguments/logic, so they must both survive and both show in the
    # panel. Only true duplicates (same file copied under two casings that parse
    # to the identical name) collapse here.
    seen = {}
    deduped = []
    for c in conch + cmdr:
        key = (c["name"], c["system"])
        if key in seen:
            # prefer the entry that actually has args / description
            prev = seen[key]
            if (len(c.get("args", [])) > len(prev.get("args", []))) or (
                c.get("desc") and not prev.get("desc")
            ):
                idx = deduped.index(prev)
                deduped[idx] = c
                seen[key] = c
            continue
        seen[key] = c
        deduped.append(c)

    conch = [c for c in deduped if c["system"] == "Conch"]
    cmdr = [c for c in deduped if c["system"] == "Cmdr"]

    # Some source files register several commands / repeat their argument list
    # (multi-register modules). Collapse duplicate argument NAMES within a single
    # command so the UI shows each parameter once, in first-seen order.
    for c in deduped:
        seen_args = set()
        cleaned = []
        for a in c.get("args", []):
            key = a["name"].lower()
            if key in seen_args:
                continue
            seen_args.add(key)
            cleaned.append(a)
        c["args"] = cleaned

    lines = []
    lines.append("--!strict")
    lines.append("-- AUTO-GENERATED command catalog for the Admin Panel.")
    lines.append("-- Source: ServerScriptService.Services.CommandsService.Commands (Conch)")
    lines.append("--         ServerScriptService.Services.CmdrService.Commands.CustomCommands (Cmdr)")
    lines.append("-- Regenerate with build_catalog.py if the command folders change.")
    lines.append("")
    lines.append("local Catalog = {}")
    lines.append("")
    lines.append("Catalog.Commands = {")
    def emit_cmd(c):
        out = []
        out.append("\t{")
        out.append(f'\t\tname = "{luaesc(c["name"])}",')
        out.append(f'\t\tsystem = "{c["system"]}",')
        out.append(f'\t\tdescription = "{luaesc(c.get("desc",""))}",')
        al = c.get("aliases") or []
        if al:
            out.append("\t\taliases = { " + ", ".join(f'"{luaesc(a)}"' for a in al) + " },")
        else:
            out.append("\t\taliases = {},")
        if c["args"]:
            out.append("\t\targs = {")
            for a in c["args"]:
                out.append("\t\t\t{ name = \"%s\", type = \"%s\", optional = %s, description = \"%s\" }," % (
                    luaesc(a["name"]), luaesc(a["type"]), "true" if a["optional"] else "false", luaesc(a["desc"])))
            out.append("\t\t},")
        else:
            out.append("\t\targs = {},")
        out.append("\t},")
        return "\n".join(out)
    for c in conch + cmdr:
        lines.append(emit_cmd(c))
    lines.append("}")
    lines.append("")
    lines.append("-- Quick category grouping by first letter / system for the UI")
    lines.append("Catalog.Stats = {")
    lines.append(f"\tConch = {len(conch)},")
    lines.append(f"\tCmdr = {len(cmdr)},")
    lines.append(f"\tTotal = {len(conch)+len(cmdr)},")
    lines.append("}")
    lines.append("")
    lines.append("return Catalog")
    return "\n".join(lines) + "\n"

if __name__ == "__main__":
    conch, cmdr = collect()
    print("Conch:", len(conch), "Cmdr:", len(cmdr), "total:", len(conch)+len(cmdr))
    lua = emit_lua(conch, cmdr)
    outdir = os.path.join(HERE, "src", "shared")
    os.makedirs(outdir, exist_ok=True)
    open(os.path.join(outdir, "CommandCatalog.lua"), "w").write(lua)
    # also json for inspection
    json.dump({"conch": conch, "cmdr": cmdr}, open(os.path.join(HERE, "catalog.json"),"w"), indent=1)
    print("wrote CommandCatalog.lua")
