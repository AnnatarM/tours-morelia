"""Mide si el buscador del corpus trae la sección correcta.

Cada caso es una pregunta de un cliente y la sección del corpus (tours/corpus/*.md) que
debería recuperarse. Sirve para cambiar el corpus o el buscador sin empeorarlo.

Uso:
    python evaluar_corpus.py
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent.parent / "backend"))
from tours.asistente import SIMILITUD_MINIMA, BuscadorCorpus  # noqa: E402

CASOS = [
 ("que pasa si llueve", "Lluvia"), ("si llueve se cancela la tirolesa", "Lluvia"),
 ("que llevo a la mariposa monarca", "Tours de naturaleza"), ("que ropa llevo al tour de tirolesa", "Tours de aventura"),
 ("puedo llevar a mi hijo de 6 al tour de leyendas", "Edades en los tours nocturnos"),
 ("mi hijo tiene 10 puede ir a la tirolesa", "Edades en los tours de aventura"),
 ("donde es el punto de encuentro del tour de cocineras", "Mercado de Dulces"),
 ("de donde sale el tour a patzcuaro", "Glorieta del Caballito: tours fuera de la ciudad"),
 ("hasta cuando puedo cancelar", "Cancelaciones y reembolsos"), ("me devuelven el dinero si cancelo", "Cancelaciones y reembolsos"),
 ("aceptan tarjeta", "Pagos"), ("como se paga", "Pagos"), ("puedo llevar a mi perro", "¿Puedo llevar a mi mascota?"),
 ("que pasa si llego tarde", "Llegar tarde"), ("puedo cambiar la fecha", "Cambios de fecha"),
 ("es accesible para silla de ruedas", "Movilidad reducida y accesibilidad"), ("cuantos guias van", "Guías por grupo"),
 ("que es el folio", "Qué es el folio"), ("soy alergico al gluten puedo ir al tour de comida", "Tours gastronómicos"),
 ("cuando es temporada de mariposas", "¿La temporada de la mariposa monarca es todo el año?"),
 ("incluye transporte", "¿Los precios incluyen transporte?"), ("a que hora salen los tours de noche", "Horarios de salida por tipo"),
 ("hace frio que me pongo", "Frío"), ("pueden ir personas mayores de 70", "Edades en los tours de aventura"),
]

# Preguntas de políticas que el corpus NO cubre: el asistente debe decir que no sabe.
SIN_RESPUESTA = ["tienen estacionamiento", "venden souvenirs", "hay wifi en la camioneta"]


def main():
    buscador = BuscadorCorpus()
    print(f"{len(buscador.fragmentos)} fragmentos en el corpus\n")
    aciertos = 0
    for pregunta, esperada in CASOS:
        fragmento, similitud = buscador.buscar(pregunta)
        bien = fragmento.seccion == esperada
        aciertos += bien
        print(f"  {'ok ' if bien else 'MAL'} {pregunta!r} -> {fragmento.seccion} ({similitud:.2f})"
              + ("" if bien else f"  [esperada: {esperada}]"))
    print(f"\nSección correcta: {aciertos} de {len(CASOS)} ({aciertos / len(CASOS):.0%})\n")

    print(f"Preguntas sin respuesta en el corpus (umbral {SIMILITUD_MINIMA}):")
    for pregunta in SIN_RESPUESTA:
        fragmento, similitud = buscador.buscar(pregunta)
        decide = "no sabe (bien)" if similitud < SIMILITUD_MINIMA else f"contesta con {fragmento.seccion}"
        print(f"  {pregunta!r}: similitud {similitud:.2f} -> {decide}")


if __name__ == "__main__":
    main()
