#!/usr/bin/env python3
import os
import shutil

REPO_DIR = os.path.dirname(os.path.abspath(__file__))
QS_DIR = os.path.expanduser("~/.config/quickshell")

if not os.path.exists(os.path.join(QS_DIR, "shell.qml")):
    raise SystemExit(f"No se encontró configuración de Quickshell en {QS_DIR}")

for folder in ("scripts", "services", "windows"):
    os.makedirs(os.path.join(QS_DIR, folder), exist_ok=True)

shutil.copy2(os.path.join(REPO_DIR, "scripts/mim_reader.py"), os.path.join(QS_DIR, "scripts/mim_reader.py"))
os.chmod(os.path.join(QS_DIR, "scripts/mim_reader.py"), 0o755)
shutil.copy2(os.path.join(REPO_DIR, "services/MimProvider.qml"), os.path.join(QS_DIR, "services/MimProvider.qml"))
shutil.copy2(os.path.join(REPO_DIR, "windows/MimRadialMenu.qml"), os.path.join(QS_DIR, "windows/MimRadialMenu.qml"))

def ensure_line(file_path, line):
    if not os.path.exists(file_path):
        return
    content = open(file_path, encoding="utf-8").read()
    if line.strip() not in content:
        with open(file_path, "a", encoding="utf-8") as f:
            if not content.endswith("\n"):
                f.write("\n")
            f.write(line.strip() + "\n")
        print(f"Registrado en {file_path}")

ensure_line(os.path.join(QS_DIR, "services/qmldir"), "singleton MimProvider 1.0 MimProvider.qml")
ensure_line(os.path.join(QS_DIR, "windows/qmldir"), "MimRadialMenu 1.0 MimRadialMenu.qml")

shell_path = os.path.join(QS_DIR, "shell.qml")
shell_txt = open(shell_path, encoding="utf-8").read()

if "MimRadialMenu" not in shell_txt:
    shutil.copy2(shell_path, shell_path + ".mim.bak")
    anchors = [
        "            VolumeSliderPopup {\n                screen: modelData\n            }",
        "            DropdownHost {\n                screen: modelData\n            }",
        "            MainBar {\n                id: mainBar\n\n                screen: modelData\n            }"
    ]
    injected = False
    for anchor in anchors:
        if anchor in shell_txt:
            shell_txt = shell_txt.replace(
                anchor,
                anchor + "\n\n            MimRadialMenu {\n                screen: modelData\n            }",
                1
            )
            injected = True
            break

    if injected:
        with open(shell_path, "w", encoding="utf-8") as f:
            f.write(shell_txt)
        print(f"Actualizado {shell_path} (respaldo en shell.qml.mim.bak)")
    else:
        print("Aviso: agrega manualmente 'MimRadialMenu { screen: modelData }' dentro de Variants en shell.qml.")

print("MIM-hub instalado correctamente.")
