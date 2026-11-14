"""Reglas del negocio de la agencia de tours.

El modelo sugiere un tipo de tour; estas reglas descartan lo que no se puede
ofrecer. Viven aparte del modelo: si mañana se cambia el árbol por otro
recomendador, las reglas siguen siendo las mismas.

Este archivo no depende de Django: también lo usa ml/generar_dataset.py.
"""

TIPOS = ("aventura", "cultural", "gastronomico", "naturaleza", "nocturno")

# Tipo que se ofrece cuando ninguna sugerencia del modelo es posible.
RESPALDO = "cultural"


def motivo_de_rechazo(tipo: str, s: dict) -> str | None:
    """Devuelve por qué el tipo de tour no es posible para la solicitud, o None si sí lo es."""
    hora = s["hora_inicio"]
    lluvia = s["clima"] == "lluvia"

    if tipo == "aventura":
        if s["edad_minima"] < 12:
            return "hay menores de 12 años"
        if s["edad_maxima"] > 65:
            return "hay personas mayores de 65 años"
        if s["movilidad_reducida"]:
            return "el grupo tiene movilidad reducida"
        if lluvia:
            return "no se opera con lluvia"
        if s["horas_disponibles"] < 4:
            return "requiere al menos 4 horas"
        if s["presupuesto_mxn"] < 600:
            return "el presupuesto mínimo es de $600 por persona"
        if not 7 <= hora <= 13:
            return "solo sale entre las 7:00 y las 13:00"

    elif tipo == "naturaleza":
        if s["movilidad_reducida"]:
            return "los senderos no son accesibles"
        if lluvia:
            return "no se opera con lluvia"
        if s["horas_disponibles"] < 3:
            return "requiere al menos 3 horas"
        if not 7 <= hora <= 15:
            return "solo sale con luz de día (7:00 a 15:00)"

    elif tipo == "nocturno":
        if hora < 18:
            return "solo sale a partir de las 18:00"
        if s["edad_minima"] < 8:
            return "no admite menores de 8 años"

    elif tipo == "gastronomico":
        if s["presupuesto_mxn"] < 350:
            return "el presupuesto mínimo es de $350 por persona"
        if not 8 <= hora <= 20:
            return "las cocinas atienden de 8:00 a 20:00"

    elif tipo == "cultural":
        if not 7 <= hora <= 18:
            return "museos y templos abren de 7:00 a 18:00"

    return None


def es_posible(tipo: str, solicitud: dict) -> bool:
    return motivo_de_rechazo(tipo, solicitud) is None
