#!/usr/bin/env python3
import os
import re

QS_DIR = os.path.expanduser("~/.config/quickshell")

# 1. Eliminar archivos principales y subvistas en windows/mim/
for rel in ("scripts/mim_reader.py", "services/MimProvider.qml", "windows/MimRadialMenu.qml"):
    p = os.path.join(QS_DIR, rel)
    if os.path.exists(p):
        os.remove(p)
        print(f"Eliminado: {p}")

mim_dir = os.path.join(QS_DIR, "windows/mim")
if os.path.isdir(mim_dir):
    for fn in os.listdir(mim_dir):
        fp = os.path.join(mim_dir, fn)
        if os.path.isfile(fp):
            os.remove(fp)
    try:
        os.rmdir(mim_dir)
        print(f"Eliminado directorio: {mim_dir}")
    except OSError:
        pass

# 2. Limpiar entradas en qmldir
for rel, needle in (("services/qmldir", "MimProvider"), ("windows/qmldir", "MimRadialMenu")):
    p = os.path.join(QS_DIR, rel)
    if os.path.exists(p):
        lines = [l for l in open(p, encoding="utf-8").readlines() if needle not in l]
        with open(p, "w", encoding="utf-8") as f:
            f.writelines(lines)

# 3. Limpiar bloque MimRadialMenu en shell.qml
shell_path = os.path.join(QS_DIR, "shell.qml")
if os.path.exists(shell_path):
    txt = open(shell_path, encoding="utf-8").read()
    txt = re.sub(r'\n\s*MimRadialMenu\s*\{\s*screen:\s*modelData\s*\}', '', txt)
    with open(shell_path, "w", encoding="utf-8") as f:
        f.write(txt)
    print(f"Limpiado: {shell_path}")

# 4. Limpiar fila MIM-hub en SettingsState.qml y campo mimHubEnabled en MachineConfig.qml
ss_path = os.path.join(QS_DIR, "services/SettingsState.qml")
if os.path.exists(ss_path):
    ss_txt = open(ss_path, encoding="utf-8").read()
    ss_txt = re.sub(
        r'\s*\{\s*"key":\s*"machine:mimHubEnabled"[\s\S]*?"default":\s*true\s*\},?',
        '',
        ss_txt
    )
    with open(ss_path, "w", encoding="utf-8") as f:
        f.write(ss_txt)

mc_path = os.path.join(QS_DIR, "services/MachineConfig.qml")
if os.path.exists(mc_path):
    mc_txt = open(mc_path, encoding="utf-8").read()
    mc_txt = re.sub(r'\n\s*property bool mimHubEnabled: true', '', mc_txt)
    mc_txt = re.sub(r'\n\s*mimHubEnabled = cfg\.mimHubEnabled !== false;', '', mc_txt)
    mc_txt = re.sub(r',\n\s*"mimHubEnabled": mimHubEnabled', '', mc_txt)
    with open(mc_path, "w", encoding="utf-8") as f:
        f.write(mc_txt)

print("MIM-hub desinstalado.")
