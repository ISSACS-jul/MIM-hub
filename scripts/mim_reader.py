#!/usr/bin/env python3
import json
import os
import re
import sqlite3

BPMIM_BASE = os.path.expanduser("~/.local/share/com.docente.bpmim")
BPMIM_DB = os.path.join(BPMIM_BASE, "localstorage/tauri_localhost_0.localstorage")
BPMIM_IMGS = os.path.join(BPMIM_BASE, "banco_imagenes")
EVMIM_JSON = os.path.expanduser("~/.local/share/com.evaluador.desktop/evmim_db.json")

SUPERSCRIPTS = str.maketrans(
    "0123456789+-=()nixaebcdofghjklmpqrstuvwxyz",
    "⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁼⁽⁾ⁿⁱˣᵃᵉᵇᶜᵈᵒᶠᵍʰʲᵏˡᵐᵖᵠʳˢᵗᵘᵛʷˣʸᶻ"
)
SUBSCRIPTS = str.maketrans(
    "0123456789+-=()aehijklmnoprstuvx",
    "₀₁₂₃₄₅₆₇₈₉₊₋₌₍₎ₐₑₕᵢⱼₖₗₘₙₒₚᵣₛₜᵤᵥₓ"
)

LATEX_SYMBOLS = {
    r"\alpha": "α", r"\beta": "β", r"\gamma": "γ", r"\Gamma": "Γ",
    r"\delta": "δ", r"\Delta": "Δ", r"\epsilon": "ε", r"\varepsilon": "ε",
    r"\zeta": "ζ", r"\eta": "η", r"\theta": "θ", r"\Theta": "Θ",
    r"\iota": "ι", r"\kappa": "κ", r"\lambda": "λ", r"\Lambda": "Λ",
    r"\mu": "μ", r"\nu": "ν", r"\xi": "ξ", r"\Xi": "Ξ",
    r"\pi": "π", r"\Pi": "Π", r"\rho": "ρ", r"\sigma": "σ",
    r"\Sigma": "Σ", r"\tau": "τ", r"\upsilon": "υ", r"\phi": "φ",
    r"\varphi": "φ", r"\Phi": "Φ", r"\chi": "χ", r"\psi": "ψ",
    r"\Psi": "Ψ", r"\omega": "ω", r"\Omega": "Ω",
    r"\times": "×", r"\cdot": "·", r"\div": "÷", r"\pm": "±", r"\mp": "∓",
    r"\leq": "≤", r"\le": "≤", r"\geq": "≥", r"\ge": "≥",
    r"\neq": "≠", r"\ne": "≠", r"\approx": "≈", r"\equiv": "≡",
    r"\sim": "∼", r"\propto": "∝", r"\infty": "∞",
    r"\rightarrow": "→", r"\to": "→", r"\Rightarrow": "⇒",
    r"\leftarrow": "←", r"\Leftarrow": "⇐", r"\leftrightarrow": "↔",
    r"\Leftrightarrow": "⇔", r"\degree": "°", r"\circ": "°",
    r"\angle": "∠", r"\triangle": "△", r"\perp": "⊥", r"\parallel": "∥",
    r"\in": "∈", r"\notin": "∉", r"\subset": "⊂", r"\subseteq": "⊆",
    r"\cup": "∪", r"\cap": "∩", r"\emptyset": "∅",
    r"\forall": "∀", r"\exists": "∃", r"\nabla": "∇", r"\partial": "∂",
    r"\int": "∫", r"\sum": "∑", r"\prod": "∏",
    r"\sin": "sen", r"\cos": "cos", r"\tan": "tan",
    r"\cot": "cot", r"\sec": "sec", r"\csc": "csc",
    r"\log": "log", r"\ln": "ln", r"\lim": "lím",
    r"\quad": "  ", r"\qquad": "    ", r"\,": " ", r"\;": " ", r"\!": ""
}

SIMPLE_FRACS = {
    ("1", "2"): "½", ("1", "3"): "⅓", ("2", "3"): "⅔",
    ("1", "4"): "¼", ("3", "4"): "¾", ("1", "5"): "⅕",
    ("1", "8"): "⅛"
}

def _convert_latex_expr(expr):
    s = expr.strip()
    s = re.sub(r"\\(?:text|mathrm|mathbf|mathit|textbf)\{([^{}]*)\}", r"\1", s)
    s = re.sub(r"\\vec\{([^{}]+)\}", lambda m: m.group(1) + "\u20d7", s)
    s = re.sub(r"\\bar\{([^{}]+)\}", lambda m: m.group(1) + "\u0304", s)
    s = re.sub(r"\\hat\{([^{}]+)\}", lambda m: m.group(1) + "\u0302", s)

    s = re.sub(
        r"\\sqrt\[([^\]]+)\]\{([^{}]+)\}",
        lambda m: m.group(1).translate(SUPERSCRIPTS) + "√(" + m.group(2) + ")",
        s
    )
    for _ in range(3):
        s = re.sub(r"\\sqrt\{([^{}]+)\}", r"√(\1)", s)

    def repl_frac(m):
        num, den = m.group(1).strip(), m.group(2).strip()
        if (num, den) in SIMPLE_FRACS:
            return SIMPLE_FRACS[(num, den)]
        n_fmt = num if re.match(r"^[A-Za-z0-9α-ωΑ-Ω]+$", num) else f"({num})"
        d_fmt = den if re.match(r"^[A-Za-z0-9α-ωΑ-Ω]+$", den) else f"({den})"
        return f"{n_fmt}/{d_fmt}"

    for _ in range(4):
        new_s = re.sub(r"\\d?frac\{([^{}]+)\}\{([^{}]+)\}", repl_frac, s)
        if new_s == s:
            break
        s = new_s

    s = s.replace(r"^\circ", "°").replace(r"^{\circ}", "°")

    for cmd in sorted(LATEX_SYMBOLS.keys(), key=len, reverse=True):
        s = s.replace(cmd, LATEX_SYMBOLS[cmd])

    s = re.sub(r"\^\{([^{}]+)\}", lambda m: m.group(1).translate(SUPERSCRIPTS), s)
    s = re.sub(r"\^([A-Za-z0-9+\-])", lambda m: m.group(1).translate(SUPERSCRIPTS), s)

    s = re.sub(r"_\{([^{}]+)\}", lambda m: m.group(1).translate(SUBSCRIPTS), s)
    s = re.sub(r"_([A-Za-z0-9+\-])", lambda m: m.group(1).translate(SUBSCRIPTS), s)

    s = s.replace(r"\left", "").replace(r"\right", "")
    s = s.replace("{", "").replace("}", "")
    return s

def format_math(text, strip_images=False):
    if not text:
        return ""
    t = str(text)
    if strip_images:
        t = re.sub(r"!\[.*?\]\(.*?\)", "", t)
        t = re.sub(r"<img[^>]*>", "", t, flags=re.I)

    t = re.sub(r"\$\$(.*?)\$\$", lambda m: "\n" + _convert_latex_expr(m.group(1)) + "\n", t, flags=re.S)
    t = re.sub(r"\$([^$\n]+?)\$", lambda m: _convert_latex_expr(m.group(1)), t)
    if "\\" in t:
        t = _convert_latex_expr(t)

    t = re.sub(r"\*\*(.*?)\*\*", r"\1", t)
    t = re.sub(r"__(.*?)__", r"\1", t)
    t = re.sub(r"\n{3,}", "\n\n", t).strip()
    return t

def clean_preview(text):
    t = format_math(text, strip_images=True)
    t = re.sub(r"[#*_`>]", "", t)
    t = re.sub(r"\s+", " ", t).strip()
    return t

def _resolve_img_path(raw_val):
    if not isinstance(raw_val, str):
        return ""
    val = raw_val.strip()
    if not val:
        return ""
    if val.startswith("data:image/"):
        return val
    if val.startswith("file://"):
        local = val[7:]
        if os.path.exists(local):
            return "file://" + local
        val = local
    if os.path.exists(val):
        return "file://" + os.path.abspath(val)
    for base in (BPMIM_IMGS, BPMIM_BASE):
        cand = os.path.join(base, val.lstrip("/"))
        if os.path.exists(cand):
            return "file://" + cand
        cand_base = os.path.join(base, os.path.basename(val))
        if os.path.exists(cand_base):
            return "file://" + cand_base
    return ""

def extract_image(q):
    for key in ("image", "imageUrl", "imagen", "img", "imageData", "attachment", "archivo", "media", "fig", "figura"):
        val = q.get(key)
        if isinstance(val, dict):
            for subk in ("url", "path", "src", "data", "file"):
                res = _resolve_img_path(val.get(subk, ""))
                if res:
                    return res
        else:
            res = _resolve_img_path(val)
            if res:
                return res

    imgs = q.get("images") or q.get("imagenes")
    if isinstance(imgs, list) and imgs:
        first = imgs[0]
        if isinstance(first, dict):
            for subk in ("url", "path", "src", "data", "file"):
                res = _resolve_img_path(first.get(subk, ""))
                if res:
                    return res
        else:
            res = _resolve_img_path(first)
            if res:
                return res

    prompt = q.get("prompt", "")
    m = re.search(r"!\[.*?\]\((.*?)\)", prompt)
    if m:
        res = _resolve_img_path(m.group(1))
        if res:
            return res
    m_html = re.search(r'<img[^>]+src=["\']([^"\']+)["\']', prompt, flags=re.I)
    if m_html:
        res = _resolve_img_path(m_html.group(1))
        if res:
            return res
    return ""

def load_bpmim():
    if not os.path.exists(BPMIM_DB):
        return []
    try:
        conn = sqlite3.connect(f"file:{BPMIM_DB}?mode=ro", uri=True)
        row = conn.execute("SELECT value FROM ItemTable WHERE key='banco_preguntas_data_v2'").fetchone()
        conn.close()
        if not row:
            return []
        raw = row[0].decode("utf-16-le", errors="ignore") if isinstance(row[0], bytes) else row[0]
        data = json.loads(raw)
        items = data if isinstance(data, list) else data.get("questions", [])
        out = []
        for q in items:
            if not isinstance(q, dict):
                continue
            opts = []
            for idx, o in enumerate(q.get("options") or []):
                if isinstance(o, dict):
                    letter = str(o.get("id") or chr(65 + idx)).upper()
                    fmt_opt = format_math(o.get("text", ""), strip_images=True)
                    opts.append({
                        "letter": letter,
                        "text": fmt_opt,
                        "clean": clean_preview(o.get("text", "")),
                        "isCorrect": bool(o.get("isCorrect", False))
                    })
            tags = [str(t) for t in (q.get("tags") or [])]
            prompt = q.get("prompt", "")
            img_uri = extract_image(q)
            fmt_prompt = format_math(prompt, strip_images=bool(img_uri))
            fmt_exp = format_math(q.get("explanation", ""), strip_images=True)
            out.append({
                "id": str(q.get("id", "")),
                "type": q.get("type", "multiple_choice"),
                "course": q.get("course", ""),
                "topic": q.get("topic", ""),
                "subtopic": q.get("subtopic", ""),
                "difficulty": q.get("difficulty", ""),
                "tags": tags,
                "prompt": fmt_prompt,
                "preview": clean_preview(prompt),
                "options": opts,
                "explanation": fmt_exp,
                "image": img_uri,
                "searchBlob": " ".join([
                    clean_preview(prompt),
                    q.get("course", ""),
                    q.get("topic", ""),
                    q.get("subtopic", ""),
                    q.get("difficulty", ""),
                    " ".join(tags)
                ]).lower()
            })
        return out
    except Exception:
        return []

def parse_field(ev, key, default):
    val = ev.get(key, default)
    if isinstance(val, str):
        try:
            return json.loads(val)
        except Exception:
            return default
    return val if val is not None else default

def _parse_period(obj, fallback=1):
    for k in ("periodo", "periodoId", "period", "numeroPeriodo"):
        v = obj.get(k)
        if isinstance(v, int) and v > 0:
            return v
        if isinstance(v, str):
            m = re.search(r"(\d+)", v)
            if m:
                return int(m.group(1))
    return fallback

def load_evmim():
    if not os.path.exists(EVMIM_JSON):
        return {"courses": [], "students": [], "config": {}}
    try:
        with open(EVMIM_JSON, encoding="utf-8") as f:
            ev = json.load(f)
        cfg = parse_field(ev, "evaluador_config", {})
        cats = parse_field(ev, "evaluador_categorias", [])
        cursos = parse_field(ev, "evaluador_cursos", [])
        asigs = parse_field(ev, "evaluador_asignaturas", [])
        ests = parse_field(ev, "evaluador_estudiantes", [])
        acts = parse_field(ev, "evaluador_actividades", [])
        cals = parse_field(ev, "evaluador_calificaciones", [])
        recs = parse_field(ev, "evaluador_recuperaciones", [])

        cat_map = {c["id"]: c for c in cats if isinstance(c, dict) and "id" in c}
        curso_map = {c["id"]: c for c in cursos if isinstance(c, dict) and "id" in c}
        asig_to_curso = {a["id"]: a.get("cursoId") for a in asigs if isinstance(a, dict) and "id" in a}
        act_map = {a["id"]: a for a in acts if isinstance(a, dict) and "id" in a}

        total_periods = 4
        if isinstance(cfg, dict):
            for pk in ("cantidadPeriodos", "numeroPeriodos", "numPeriodos", "totalPeriodos", "periodos"):
                pv = cfg.get(pk)
                if isinstance(pv, int) and pv > 0:
                    total_periods = pv
                    break
                if isinstance(pv, list) and len(pv) > 0:
                    total_periods = len(pv)
                    break

        max_per_seen = total_periods
        for a in acts:
            if isinstance(a, dict):
                max_per_seen = max(max_per_seen, _parse_period(a, 1))

        cals_by_est = {}
        for cal in cals:
            if not isinstance(cal, dict):
                continue
            eid = cal.get("estudianteId")
            nota = cal.get("nota")
            if eid and isinstance(nota, (int, float)):
                cals_by_est.setdefault(eid, []).append(cal)

        recs_by_est = {}
        for r in recs:
            if isinstance(r, dict) and r.get("estudianteId"):
                recs_by_est.setdefault(r["estudianteId"], []).append(r)

        students_out = []
        course_cat_acc = {}
        course_cat_act_acc = {}
        course_est_count = {}

        for e in ests:
            if not isinstance(e, dict):
                continue
            eid = e.get("id", "")
            cids = e.get("cursoIds") or []
            cid = cids[0] if cids else ""
            cinfo = curso_map.get(cid, {})
            cname = cinfo.get("nombre", cid or "Sin curso")
            if cid:
                course_est_count[cid] = course_est_count.get(cid, 0) + 1

            est_cals = cals_by_est.get(eid, [])
            by_cat = {}
            by_period = {}

            for cal in est_cals:
                act_id = cal.get("actividadId", "")
                act = act_map.get(act_id)
                if not act:
                    continue
                cat_id = act.get("categoriaId", "")
                per = _parse_period(act, _parse_period(cal, 1))
                max_per_seen = max(max_per_seen, per)
                nota = float(cal["nota"])
                by_cat.setdefault(cat_id, []).append(nota)
                by_period.setdefault(per, {}).setdefault(cat_id, []).append(nota)
                if cid:
                    course_cat_acc.setdefault(cid, {}).setdefault(cat_id, []).append(nota)
                    course_cat_act_acc.setdefault(cid, {}).setdefault(cat_id, {}).setdefault(act_id, []).append(nota)

            cat_summary = []
            for c in cats:
                cid_cat = c.get("id", "")
                notas = by_cat.get(cid_cat, [])
                avg = round(sum(notas) / len(notas), 1) if notas else None
                cat_summary.append({
                    "id": cid_cat,
                    "nombre": c.get("nombre", cid_cat),
                    "peso": c.get("pesoPorcentaje", 0),
                    "color": c.get("color", "#60a5fa"),
                    "promedio": avg,
                    "count": len(notas)
                })

            period_summary = []
            period_avgs = []
            for per in range(1, max_per_seen + 1):
                p_cats = by_period.get(per, {})
                w_sum, w_tot = 0.0, 0.0
                for cid_cat, notas in p_cats.items():
                    peso = float(cat_map.get(cid_cat, {}).get("pesoPorcentaje", 1) or 1)
                    w_sum += (sum(notas) / len(notas)) * peso
                    w_tot += peso
                p_avg = round(w_sum / w_tot, 1) if w_tot > 0 else None
                if p_avg is not None:
                    period_avgs.append(p_avg)
                period_summary.append({
                    "periodo": per,
                    "promedio": p_avg
                })

            annual_avg = round(sum(period_avgs) / len(period_avgs), 1) if period_avgs else None
            full_name = f"{e.get('nombre', '')} {e.get('apellido', '')}".strip()

            students_out.append({
                "id": eid,
                "codigo": e.get("codigo", ""),
                "nombre": full_name,
                "cursoId": cid,
                "curso": cname,
                "categorias": cat_summary,
                "periodos": period_summary,
                "promedioAnual": annual_avg,
                "recuperaciones": len(recs_by_est.get(eid, [])),
                "totalNotas": len(est_cals),
                "searchBlob": f"{full_name} {e.get('codigo', '')} {cname}".lower()
            })

        acts_by_course_cat = {}
        for a in acts:
            if not isinstance(a, dict):
                continue
            a_cid = a.get("cursoId") or asig_to_curso.get(a.get("asignaturaId", ""), "")
            a_cat = a.get("categoriaId", "")
            if a_cid and a_cat:
                acts_by_course_cat.setdefault(a_cid, {}).setdefault(a_cat, []).append(a)

        courses_out = []
        for c in cursos:
            cid = c.get("id", "")
            c_cats = []
            for cat in cats:
                cat_id = cat.get("id", "")
                notas = course_cat_acc.get(cid, {}).get(cat_id, [])
                avg = round(sum(notas) / len(notas), 1) if notas else 0.0

                act_notas_map = course_cat_act_acc.get(cid, {}).get(cat_id, {})
                known_acts = acts_by_course_cat.get(cid, {}).get(cat_id, [])
                seen_act_ids = set()
                act_list = []

                for a in known_acts:
                    aid = a.get("id", "")
                    seen_act_ids.add(aid)
                    anotas = act_notas_map.get(aid, [])
                    act_list.append({
                        "id": aid,
                        "nombre": a.get("nombre", "Actividad"),
                        "periodo": _parse_period(a, 1),
                        "promedio": round(sum(anotas) / len(anotas), 1) if anotas else None,
                        "count": len(anotas)
                    })

                for aid, anotas in act_notas_map.items():
                    if aid not in seen_act_ids:
                        aobj = act_map.get(aid, {})
                        act_list.append({
                            "id": aid,
                            "nombre": aobj.get("nombre", "Actividad"),
                            "periodo": _parse_period(aobj, 1),
                            "promedio": round(sum(anotas) / len(anotas), 1) if anotas else None,
                            "count": len(anotas)
                        })

                act_list.sort(key=lambda x: (x["periodo"], x["nombre"]))

                c_cats.append({
                    "id": cat_id,
                    "nombre": cat.get("nombre", cat_id),
                    "peso": cat.get("pesoPorcentaje", 0),
                    "color": cat.get("color", "#60a5fa"),
                    "promedio": avg,
                    "hasData": len(notas) > 0,
                    "actividades": act_list
                })
            courses_out.append({
                "id": cid,
                "nombre": c.get("nombre", cid),
                "anio": c.get("anio", ""),
                "periodoActual": c.get("periodoActual", 1),
                "estudiantes": course_est_count.get(cid, 0),
                "categorias": c_cats,
                "searchBlob": f"curso {c.get('nombre', '')} {c.get('anio', '')}".lower()
            })

        return {
            "courses": courses_out,
            "students": sorted(students_out, key=lambda x: x["nombre"]),
            "config": cfg
        }
    except Exception:
        return {"courses": [], "students": [], "config": {}}


SCHEDULE_JSON = os.path.expanduser("~/.local/share/mim-hub/horario.json")

def load_schedule():
    if not os.path.exists(SCHEDULE_JSON):
        return []
    try:
        with open(SCHEDULE_JSON, encoding="utf-8") as f:
            data = json.load(f)
        blocks = data if isinstance(data, list) else data.get("blocks", [])
        clean = []
        for idx, b in enumerate(blocks):
            if not isinstance(b, dict):
                continue
            clean.append({
                "id": str(b.get("id") or f"blk_{idx}"),
                "day": int(b.get("day", 1)),
                "start": str(b.get("start", "07:00")),
                "end": str(b.get("end", "08:00")),
                "course": str(b.get("course", "")),
                "subject": str(b.get("subject", "")),
                "room": str(b.get("room", ""))
            })
        clean.sort(key=lambda x: (x["day"], x["start"]))
        return clean
    except Exception:
        return []

if __name__ == "__main__":
    print(json.dumps({
        "questions": load_bpmim(),
        "evmim": load_evmim(),
        "schedule": load_schedule()
    }, ensure_ascii=False))
