# MIM-hub

Menú radial de esquina para Quickshell integrado con BPMIM (banco de preguntas) y EvMIM (evaluador docente).

## Instalación en otro PC

    git clone <URL_DE_TU_REPO_MIM-hub>
    cd MIM-hub
    python3 install.py

## Desinstalación

    python3 uninstall.py

## Personalización (`windows/MimRadialMenu.qml`)
- Cambiar esquina: modifica `property string corner: "bottom-right"` (`"bottom-left"`, `"top-right"`, `"top-left"`).
- Añadir pétalos: agrega un objeto `{ id, label, sub, glyph, accent, view }` al arreglo `petals`.
