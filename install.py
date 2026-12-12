#!/usr/bin/env python3
import json
import os
import shutil

REPO_DIR = os.path.dirname(os.path.abspath(__file__))
QS_DIR = os.path.expanduser("~/.config/quickshell")
DATA_DIR = os.path.expanduser("~/.local/share/mim-hub")

if not os.path.exists(os.path.join(QS_DIR, "shell.qml")):
    raise SystemExit(f"No se encontró configuración de Quickshell en {QS_DIR}")

for folder in ("scripts", "services", "windows", "windows/mim"):
    os.makedirs(os.path.join(QS_DIR, folder), exist_ok=True)

# 1. Copiar scripts, provider, menú radial y subvistas modulares
shutil.copy2(os.path.join(REPO_DIR, "scripts/mim_reader.py"), os.path.join(QS_DIR, "scripts/mim_reader.py"))
os.chmod(os.path.join(QS_DIR, "scripts/mim_reader.py"), 0o755)
shutil.copy2(os.path.join(REPO_DIR, "services/MimProvider.qml"), os.path.join(QS_DIR, "services/MimProvider.qml"))
shutil.copy2(os.path.join(REPO_DIR, "windows/MimRadialMenu.qml"), os.path.join(QS_DIR, "windows/MimRadialMenu.qml"))

repo_mim_dir = os.path.join(REPO_DIR, "windows/mim")
if os.path.isdir(repo_mim_dir):
    for fn in os.listdir(repo_mim_dir):
        if fn.endswith(".qml"):
            shutil.copy2(os.path.join(repo_mim_dir, fn), os.path.join(QS_DIR, "windows/mim", fn))

# 2. Crear archivo inicial de horario solo si no existe
os.makedirs(DATA_DIR, exist_ok=True)
sched_path = os.path.join(DATA_DIR, "horario.json")
if not os.path.exists(sched_path):
    with open(sched_path, "w", encoding="utf-8") as f:
        json.dump({"blocks": []}, f, ensure_ascii=False, indent=2)

# 3. Registrar singleton y componente en qmldir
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

# 4. Integrar toggle machine:mimHubEnabled en MachineConfig.qml y SettingsState.qml
mc_path = os.path.join(QS_DIR, "services/MachineConfig.qml")
if os.path.exists(mc_path):
    mc_txt = open(mc_path, encoding="utf-8").read()
    if "mimHubEnabled" not in mc_txt:
        mc_txt = mc_txt.replace(
            "property bool simpleAnimations: false",
            "property bool simpleAnimations: false\n    property bool mimHubEnabled: true",
            1
        )
        mc_txt = mc_txt.replace(
            "simpleAnimations = cfg.simpleAnimations === true;",
            "simpleAnimations = cfg.simpleAnimations === true;\n        mimHubEnabled = cfg.mimHubEnabled !== false;",
            1
        )
        mc_txt = mc_txt.replace(
            '"simpleAnimations": simpleAnimations',
            '"simpleAnimations": simpleAnimations,\n            "mimHubEnabled": mimHubEnabled',
            1
        )
        with open(mc_path, "w", encoding="utf-8") as f:
            f.write(mc_txt)
        print("Añadido soporte mimHubEnabled en MachineConfig.qml")

ss_path = os.path.join(QS_DIR, "services/SettingsState.qml")
if os.path.exists(ss_path):
    ss_txt = open(ss_path, encoding="utf-8").read()
    if "machine:mimHubEnabled" not in ss_txt and '"name": "Bar & Features"' in ss_txt:
        b_idx = ss_txt.find('"name": "Bar & Features"')
        r_idx = ss_txt.find('"rows": [', b_idx)
        if r_idx != -1:
            ins = r_idx + len('"rows": [')
            row_def = '''
                {
                    "key": "machine:mimHubEnabled",
                    "label": "MIM-hub",
                    "desc": "Side radial menu for BPMIM questions, EvMIM courses/students and weekly schedule.",
                    "type": "toggle",
                    "default": true
                },'''
            ss_txt = ss_txt[:ins] + row_def + ss_txt[ins:]
            with open(ss_path, "w", encoding="utf-8") as f:
                f.write(ss_txt)
            print("Añadido interruptor MIM-hub en SettingsState.qml")

# 5. Inyectar MimRadialMenu en shell.qml si aún no está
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
