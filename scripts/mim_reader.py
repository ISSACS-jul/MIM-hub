#!/usr/bin/env python3
import json, os, re, sqlite3

BPMIM_DB = os.path.expanduser("~/.local/share/com.docente.bpmim/localstorage/tauri_localhost_0.localstorage")
BPMIM_IMGS = os.path.expanduser("~/.local/share/com.docente.bpmim/banco_imagenes")
EVMIM_JSON = os.path.expanduser("~/.local/share/com.evaluador.desktop/evmim_db.json")

def clean_preview(text):
    if not text:
        return ""
    t = re.sub(r"\$\$(.*?)\$\$", r"[\1]", text, flags=re.S)
    t = re.sub(r"\$(.*?)\$", r"\1", t)
    t = re.sub(r"!\[.*?\]\(.*?\)", "[Imagen]", t)
    t = re.sub(r"[#*_`>]", "", t)
    t = re.sub(r"\s+", " ", t).strip()
    return t

def extract_image(q):
    for key in ("image", "imageUrl", "imagen", "img"):
        val = q.get(key)
        if isinstance(val, str) and val.strip():
            if os.path.exists(val):
                return "file://" + val
            cand = os.path.join(BPMIM_IMGS, os.path.basename(val))
            if os.path.exists(cand):
                return "file://" + cand
    m = re.search(r"!\[.*?\]\((.*?)\)", q.get("prompt", ""))
    if m:
        p = m.group(1).strip()
        if os.path.exists(p):
            return "file://" + p
        cand = os.path.join(BPMIM_IMGS, os.path.basename(p))
        if os.path.exists(cand):
            return "file://" + cand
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
                    opts.append({
                        "letter": letter,
                        "text": o.get("text", ""),
                        "clean": clean_preview(o.get("text", "")),
                        "isCorrect": bool(o.get("isCorrect", False))
                    })
            tags = [str(t) for t in (q.get("tags") or [])]
            prompt = q.get("prompt", "")
            out.append({
                "id": str(q.get("id", "")),
                "type": q.get("type", "multiple_choice"),
                "course": q.get("course", ""),
                "topic": q.get("topic", ""),
                "subtopic": q.get("subtopic", ""),
                "difficulty": q.get("difficulty", ""),
                "tags": tags,
                "prompt": prompt,
                "preview": clean_preview(prompt),
                "options": opts,
                "explanation": q.get("explanation", ""),
                "image": extract_image(q),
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

def load_evmim():
    if not os.path.exists(EVMIM_JSON):
        return {"courses": [], "students": [], "config": {}}
    try:
        ev = json.load(open(EVMIM_JSON, encoding="utf-8"))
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

        # Mapear calificaciones por estudiante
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
        course_cat_acc = {}   # cid -> catId -> [notas]
        course_est_count = {} # cid -> int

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
            by_cat = {}    # catId -> [notas]
            by_period = {} # periodo -> catId -> [notas]

            for cal in est_cals:
                act = act_map.get(cal.get("actividadId"))
                if not act:
                    continue
                cat_id = act.get("categoriaId", "")
                per = act.get("periodo", 1)
                nota = float(cal["nota"])
                by_cat.setdefault(cat_id, []).append(nota)
                by_period.setdefault(per, {}).setdefault(cat_id, []).append(nota)
                if cid:
                    course_cat_acc.setdefault(cid, {}).setdefault(cat_id, []).append(nota)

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
            for per in sorted(by_period.keys()):
                p_cats = by_period[per]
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

        courses_out = []
        for c in cursos:
            cid = c.get("id", "")
            c_cats = []
            for cat in cats:
                cat_id = cat.get("id", "")
                notas = course_cat_acc.get(cid, {}).get(cat_id, [])
                avg = round(sum(notas) / len(notas), 1) if notas else 0.0
                c_cats.append({
                    "id": cat_id,
                    "nombre": cat.get("nombre", cat_id),
                    "peso": cat.get("pesoPorcentaje", 0),
                    "color": cat.get("color", "#60a5fa"),
                    "promedio": avg,
                    "hasData": len(notas) > 0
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

if __name__ == "__main__":
    print(json.dumps({
        "questions": load_bpmim(),
        "evmim": load_evmim()
    }, ensure_ascii=False))
