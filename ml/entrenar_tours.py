"""Entrena el árbol de decisión que recomienda el tipo de tour y lo guarda en un .joblib.

Requiere: pip install pandas scikit-learn joblib

Uso:
    python entrenar_tours.py
    python entrenar_tours.py --profundidad 6
"""

import argparse
import sys
from pathlib import Path

import joblib
import pandas as pd
from sklearn.compose import ColumnTransformer
from sklearn.metrics import classification_report, confusion_matrix
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder
from sklearn.tree import DecisionTreeClassifier, export_text

AQUI = Path(__file__).resolve().parent
BACKEND = AQUI.parent / "backend"
sys.path.insert(0, str(BACKEND))
from tours.reglas import es_posible  # noqa: E402

NUMERICAS = [
    "num_personas", "edad_minima", "edad_maxima", "presupuesto_mxn",
    "horas_disponibles", "hora_inicio", "movilidad_reducida",
]
CATEGORICAS = ["nivel_actividad", "interes", "clima", "tipo_grupo"]
OBJETIVO = "tour_recomendado"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--datos", default=str(AQUI / "solicitudes_tours.csv"))
    parser.add_argument("--profundidad", type=int, default=8)
    parser.add_argument("--salida", default=str(BACKEND / "tours" / "modelo" / "modelo_tours.joblib"))
    args = parser.parse_args()

    datos = pd.read_csv(args.datos)
    x, y = datos[NUMERICAS + CATEGORICAS], datos[OBJETIVO]
    x_entreno, x_prueba, y_entreno, y_prueba = train_test_split(
        x, y, test_size=0.2, stratify=y, random_state=42)

    modelo = Pipeline([
        ("preparacion", ColumnTransformer([
            ("numericas", "passthrough", NUMERICAS),
            ("categoricas", OneHotEncoder(handle_unknown="ignore"), CATEGORICAS),
        ])),
        ("arbol", DecisionTreeClassifier(
            max_depth=args.profundidad, min_samples_leaf=5, random_state=42)),
    ])
    modelo.fit(x_entreno, y_entreno)

    prediccion = modelo.predict(x_prueba)
    print(f"Exactitud con datos de prueba: {(prediccion == y_prueba).mean():.1%}\n")
    print(classification_report(y_prueba, prediccion, digits=3, zero_division=0))

    etiquetas = sorted(y.unique())
    print(pd.DataFrame(confusion_matrix(y_prueba, prediccion, labels=etiquetas),
                       index=etiquetas, columns=etiquetas), "\n")

    nombres = [n.split("__", 1)[1] for n in modelo.named_steps["preparacion"].get_feature_names_out()]
    print(export_text(modelo.named_steps["arbol"], feature_names=nombres, max_depth=3))

    # ¿Cuántas veces el modelo sugiere algo que las reglas del negocio prohíben?
    sugerido = modelo.predict(x)
    imposibles = sum(
        not es_posible(tipo, fila) for tipo, fila in zip(sugerido, x.to_dict("records")))
    print(f"Sugerencias imposibles en todo el dataset: {imposibles} de {len(x)} "
          f"({imposibles / len(x):.1%}) -> las corrigen las reglas")

    Path(args.salida).parent.mkdir(parents=True, exist_ok=True)
    joblib.dump(modelo, args.salida)
    print("Modelo guardado en", args.salida)


if __name__ == "__main__":
    main()
