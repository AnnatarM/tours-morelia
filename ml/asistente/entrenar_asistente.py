"""Entrena el clasificador de intenciones del asistente del comprador.

Lee preguntas_comprador.csv (texto,intencion), entrena TF-IDF (palabras y fragmentos de
caracteres, que aguantan faltas de ortografía) + regresión logística, imprime métricas
y guarda backend/tours/modelo/modelo_asistente.joblib.

En el CSV, la palabra FOLIO (en mayúsculas) marca dónde el cliente escribe su folio;
aquí se cambia por folios al azar para que el modelo vea folios de verdad.

Uso:
    python entrenar_asistente.py
"""

import argparse
import random
import sys
from pathlib import Path

import joblib
import pandas as pd
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import classification_report
from sklearn.model_selection import StratifiedKFold, cross_val_score, train_test_split
from sklearn.pipeline import FeatureUnion, Pipeline

AQUI = Path(__file__).resolve().parent
BACKEND = AQUI.parent.parent / "backend"
sys.path.insert(0, str(BACKEND))
from tours.texto import preparar_texto  # noqa: E402

# Frases que NO están en el CSV, escritas aparte, para ver si el modelo generaliza.
FRASES_NUEVAS = [
    ("qué onda, buen día", "saludo"),
    ("muchas gracias, eso era", "despedida"),
    ("me pasas la info de mi reserva 7c2e91ab", "consultar_folio"),
    ("no encuentro mi reservación", "consultar_folio"),
    ("¿por qué me salió el tour cultural y no el de aventura?", "por_que_tipo"),
    ("¿qué tour nos conviene si vamos con dos niños?", "pedir_recomendacion"),
    ("¿tienen tours para la noche?", "buscar_tour"),
    ("¿hay recorridos de comida típica?", "buscar_tour"),
    ("si está lloviendo, ¿sale el tour de tirolesa?", "pregunta_politicas"),
    ("¿qué ropa llevo para el santuario?", "pregunta_politicas"),
    ("¿cuánto me cobran si cancelo un día antes?", "pregunta_politicas"),
    ("¿quién ganó el mundial?", "fuera_de_dominio"),
]


def con_folios(textos, rnd):
    return [t.replace("FOLIO", "".join(rnd.choices("0123456789ABCDEF", k=7)) + rnd.choice("0123456789"))
            for t in textos]


def crear_modelo():
    return Pipeline([
        ("tfidf", FeatureUnion([
            ("palabras", TfidfVectorizer(ngram_range=(1, 2), strip_accents="unicode", sublinear_tf=True)),
            ("caracteres", TfidfVectorizer(analyzer="char_wb", ngram_range=(2, 5),
                                           strip_accents="unicode", sublinear_tf=True)),
        ])),
        ("clf", LogisticRegression(max_iter=3000, C=10)),
    ])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--datos", default=str(AQUI / "preguntas_comprador.csv"))
    parser.add_argument("--salida", default=str(BACKEND / "tours" / "modelo" / "modelo_asistente.joblib"))
    args = parser.parse_args()

    rnd = random.Random(42)
    datos = pd.read_csv(args.datos)
    print(f"{len(datos)} frases, {datos['intencion'].nunique()} intenciones")
    print(datos["intencion"].value_counts().to_string(), "\n")

    textos = [preparar_texto(t) for t in con_folios(datos["texto"], rnd)]
    x_entrena, x_prueba, y_entrena, y_prueba = train_test_split(
        textos, datos["intencion"], test_size=0.25, random_state=42, stratify=datos["intencion"])

    cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
    validacion = cross_val_score(crear_modelo(), textos, datos["intencion"], cv=cv)
    print(f"Validación cruzada (5 partes): {validacion.mean():.1%} en promedio "
          f"(de {validacion.min():.1%} a {validacion.max():.1%})")

    modelo = crear_modelo()
    modelo.fit(x_entrena, y_entrena)
    print(f"Exactitud con el 25 % de prueba: {modelo.score(x_prueba, y_prueba):.1%}\n")
    print(classification_report(y_prueba, modelo.predict(x_prueba), zero_division=0))

    aciertos = 0
    print("Frases nuevas (no están en el CSV):")
    for frase, esperada in FRASES_NUEVAS:
        obtenida = modelo.predict([preparar_texto(frase)])[0]
        aciertos += obtenida == esperada
        marca = "ok " if obtenida == esperada else "MAL"
        print(f"  {marca} {frase!r} -> {obtenida} (esperada {esperada})")
    print(f"Aciertos en frases nuevas: {aciertos} de {len(FRASES_NUEVAS)}\n")

    # El modelo que se guarda se entrena con todas las frases.
    modelo.fit(textos, datos["intencion"])
    Path(args.salida).parent.mkdir(parents=True, exist_ok=True)
    joblib.dump(modelo, args.salida)
    print("Modelo guardado en", args.salida)


if __name__ == "__main__":
    main()
