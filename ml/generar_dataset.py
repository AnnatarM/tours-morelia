"""Genera un dataset sintético de solicitudes de tour con el tipo de tour recomendado.

Cada fila es un grupo que pide un tour. La etiqueta (tour_recomendado) se calcula
con una puntuación por tipo (interés, nivel de actividad, tipo de grupo, hora,
presupuesto, clima), se descartan los tipos que las reglas del negocio prohíben
y se agrega ruido, para que no sea una tabla de reglas perfecta.

Uso:
    python generar_dataset.py
    python generar_dataset.py --filas 12000 --semilla 7 --salida solicitudes_tours.csv
"""

import argparse
import csv
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "backend"))
from tours.reglas import RESPALDO, TIPOS, es_posible  # noqa: E402

COLUMNAS = [
    "id_solicitud", "num_personas", "edad_minima", "edad_maxima", "presupuesto_mxn",
    "horas_disponibles", "hora_inicio", "movilidad_reducida", "nivel_actividad",
    "interes", "clima", "tipo_grupo", "tour_recomendado",
]


def solicitud_al_azar(rnd: random.Random) -> dict:
    tipo_grupo = rnd.choices(
        ["familia", "pareja", "amigos", "solo", "escolar"], [30, 22, 25, 13, 10])[0]
    if tipo_grupo == "familia":
        personas, e_min, e_max = rnd.randint(3, 8), rnd.randint(3, 16), rnd.randint(35, 78)
    elif tipo_grupo == "pareja":
        personas, e_min = 2, rnd.randint(20, 60)
        e_max = e_min + rnd.randint(0, 8)
    elif tipo_grupo == "amigos":
        personas, e_min = rnd.randint(3, 12), rnd.randint(18, 40)
        e_max = e_min + rnd.randint(0, 15)
    elif tipo_grupo == "solo":
        personas = 1
        e_min = e_max = rnd.randint(18, 72)
    else:  # escolar
        personas, e_min = rnd.randint(10, 15), rnd.randint(8, 16)
        e_max = rnd.randint(28, 55)

    return {
        "num_personas": personas,
        "edad_minima": e_min,
        "edad_maxima": e_max,
        "presupuesto_mxn": int(rnd.triangular(150, 2000, 550) // 10 * 10),
        "horas_disponibles": round(rnd.triangular(1.5, 10, 4) * 2) / 2,
        "hora_inicio": rnd.choices(range(7, 22), [4, 9, 12, 12, 10, 8, 6, 5, 5, 5, 5, 7, 6, 4, 2])[0],
        "movilidad_reducida": 1 if rnd.random() < 0.08 else 0,
        "nivel_actividad": rnd.choices(["bajo", "medio", "alto"], [35, 40, 25])[0],
        "interes": rnd.choices(
            ["historia", "comida", "naturaleza", "adrenalina", "fotografia"], [26, 24, 20, 15, 15])[0],
        "clima": rnd.choices(["despejado", "frio", "lluvia"], [62, 20, 18])[0],
        "tipo_grupo": tipo_grupo,
    }


def puntuar(s: dict, rnd: random.Random) -> dict:
    p = dict.fromkeys(TIPOS, 0.0)

    interes = s["interes"]
    if interes == "historia":
        p["cultural"] += 3
    elif interes == "comida":
        p["gastronomico"] += 3
    elif interes == "naturaleza":
        p["naturaleza"] += 3
    elif interes == "adrenalina":
        p["aventura"] += 3
    else:  # fotografia
        p["cultural"] += 1.5
        p["naturaleza"] += 1.5
        p["nocturno"] += 1

    nivel = s["nivel_actividad"]
    if nivel == "alto":
        p["aventura"] += 1.5
        p["naturaleza"] += 1
    elif nivel == "medio":
        p["naturaleza"] += 0.8
        p["cultural"] += 0.3
    else:
        p["cultural"] += 1
        p["gastronomico"] += 1

    grupo = s["tipo_grupo"]
    if grupo == "familia":
        p["cultural"] += 0.6
        p["naturaleza"] += 0.4
    elif grupo == "pareja":
        p["gastronomico"] += 0.6
        p["nocturno"] += 0.8
    elif grupo == "amigos":
        p["aventura"] += 0.6
        p["nocturno"] += 0.6
    elif grupo == "escolar":
        p["cultural"] += 1.2
    else:
        p["cultural"] += 0.3

    if s["hora_inicio"] >= 18:
        p["nocturno"] += 3
    if s["presupuesto_mxn"] < 350:
        p["cultural"] += 1
    elif s["presupuesto_mxn"] > 900:
        p["aventura"] += 0.5
        p["gastronomico"] += 0.5
    if s["horas_disponibles"] < 3:
        p["cultural"] += 0.5
        p["gastronomico"] += 0.5
    if s["clima"] == "lluvia":
        p["gastronomico"] += 0.8
        p["cultural"] += 0.5

    # Dos asesores con la misma información no siempre deciden igual.
    return {t: v + rnd.gauss(0, 0.6) for t, v in p.items()}


def etiquetar(s: dict, rnd: random.Random, ruido: float) -> str:
    puntos = puntuar(s, rnd)
    posibles = sorted((t for t in TIPOS if es_posible(t, s)), key=lambda t: -puntos[t])
    if not posibles:
        return RESPALDO
    if len(posibles) > 1 and rnd.random() < ruido:
        return posibles[1]
    return posibles[0]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--filas", type=int, default=10000)
    parser.add_argument("--semilla", type=int, default=42)
    parser.add_argument("--ruido", type=float, default=0.06)
    parser.add_argument("--salida", default=str(Path(__file__).resolve().parent / "solicitudes_tours.csv"))
    args = parser.parse_args()

    rnd = random.Random(args.semilla)
    with open(args.salida, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=COLUMNAS)
        w.writeheader()
        for i in range(1, args.filas + 1):
            s = solicitud_al_azar(rnd)
            s["tour_recomendado"] = etiquetar(s, rnd, args.ruido)
            s["id_solicitud"] = f"S{i:05d}"
            w.writerow(s)
    print(f"{args.filas} solicitudes guardadas en {args.salida}")


if __name__ == "__main__":
    main()
