#!/usr/bin/env python3
import os
import re

QS_DIR = os.path.expanduser("~/.config/quickshell")

for rel in ("scripts/mim_reader.py", "services/MimProvider.qml", "windows/MimRadialMenu.qml"):
    p = os.path.join(QS_DIR, rel)
    if os.path.exists(p):
        os.remove(p)
        print(f"Eliminado: {p}")

for rel, needle in (("services/qmldir", "MimProvider"), ("windows/qmldir", "MimRadialMenu")):
    p = os.path.join(QS_DIR, rel)
    if os.path.exists(p):
        lines = [l for l in open(p, encoding="utf-8").readlines() if needle not in l]
        with open(p, "w", encoding="utf-8") as f:
            f.writelines(lines)

shell_path = os.path.join(QS_DIR, "shell.qml")
if os.path.exists(shell_path):
    txt = open(shell_path, encoding="utf-8").read()
    txt = re.sub(r'\n\s*MimRadialMenu\s*\{\s*screen:\s*modelData\s*\}', '', txt)
    with open(shell_path, "w", encoding="utf-8") as f:
        f.write(txt)
    print(f"Limpiado: {shell_path}")

print("MIM-hub desinstalado.")
