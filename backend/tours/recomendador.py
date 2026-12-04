"""Recomendador de tipo de tour: el modelo propone, las reglas del negocio deciden.

El modelo habla de clases y probabilidades; el resto de la plataforma solo
entiende una Sugerencia. RecomendadorArbol es el adaptador entre los dos.

Si el modelo no se puede usar (falta el .joblib, se corrompió o falla al predecir),
sugerir_con_respaldo() responde con RecomendadorReglas: la plataforma sigue
recomendando y reservando, aunque sin el árbol.
"""

import logging
import os

from abc import ABC, abstractmethod
from dataclasses import asdict, dataclass, field
from functools import lru_cache
from pathlib import Path

import joblib
import pandas as pd

from .reglas import RESPALDO, motivo_de_rechazo

logger = logging.getLogger(__name__)

RUTA_MODELO = Path(__file__).resolve().parent / "modelo" / "modelo_tours.joblib"

CAMPOS_NUMERICOS = [
    "num_personas", "edad_minima", "edad_maxima", "presupuesto_mxn",
    "horas_disponibles", "hora_inicio", "movilidad_reducida",
]
OPCIONES = {
    "nivel_actividad": ["bajo", "medio", "alto"],
    "interes": ["historia", "comida", "naturaleza", "adrenalina", "fotografia"],
    "clima": ["despejado", "frio", "lluvia"],
    "tipo_grupo": ["familia", "pareja", "amigos", "solo", "escolar"],
}
CAMPOS_TEXTO = list(OPCIONES)
CAMPOS = CAMPOS_NUMERICOS + CAMPOS_TEXTO


@dataclass(frozen=True)
class Sugerencia:
    tipo: str                 # tipo de tour recomendado al final
    confianza: float          # probabilidad que el modelo le dio a ese tipo
    corregido: bool           # True si las reglas descartaron la primera opción del modelo
    preferido_modelo: str     # lo que el modelo habría elegido sin reglas
    motivo: str
    ranking: list = field(default_factory=list)  # [{tipo, probabilidad, posible, rechazo}]
    respaldo: bool = False    # True si respondió el respaldo por reglas porque el modelo falló

    def como_dict(self) -> dict:
        return asdict(self)


class RecomendadorTours(ABC):
    @abstractmethod
    def sugerir(self, solicitud: dict) -> Sugerencia:
        pass


class RecomendadorArbol(RecomendadorTours):
    def __init__(self, ruta=RUTA_MODELO):
        self._modelo = joblib.load(ruta)

    def sugerir(self, solicitud):
        datos = pd.DataFrame([solicitud], columns=CAMPOS)
        probabilidades = self._modelo.predict_proba(datos)[0]
        pares = sorted(zip(self._modelo.classes_, probabilidades), key=lambda par: -par[1])
        return _decidir(pares, solicitud)


def _decidir(pares, solicitud, respaldo=False) -> Sugerencia:
    """Recorre los tipos en el orden propuesto y se queda con el primero que las reglas permiten."""
    preferido = pares[0][0]
    ranking = []
    for tipo, p in pares:
        rechazo = motivo_de_rechazo(tipo, solicitud)
        ranking.append({
            "tipo": tipo,
            "probabilidad": round(float(p), 3),
            "posible": rechazo is None,
            "rechazo": rechazo,
        })

    origen = ("respaldo por interés y reglas (el modelo no está disponible)" if respaldo
              else None)
    for fila in ranking:
        if fila["posible"]:
            tipo = fila["tipo"]
            motivo = origen or f"árbol de decisión, confianza {fila['probabilidad']:.0%}"
            if tipo != preferido:
                quien = "el interés del grupo apuntaba a" if respaldo else "el modelo prefería"
                motivo += (f"; {quien} {preferido}, pero las reglas lo "
                           f"descartaron: {ranking[0]['rechazo']}")
            return Sugerencia(tipo, fila["probabilidad"], tipo != preferido,
                              preferido, motivo, ranking, respaldo)

    return Sugerencia(RESPALDO, 0.0, True, preferido,
                      "ningún tipo sugerido era posible; se ofrece el recorrido de respaldo",
                      ranking, respaldo)


# Orden de preferencia cuando no hay modelo: primero el tipo que pide el interés del grupo
# (como en ml/generar_dataset.py) y después los más parecidos.
ORDEN_POR_INTERES = {
    "historia": ["cultural", "gastronomico", "nocturno", "naturaleza", "aventura"],
    "comida": ["gastronomico", "cultural", "nocturno", "naturaleza", "aventura"],
    "naturaleza": ["naturaleza", "cultural", "aventura", "gastronomico", "nocturno"],
    "adrenalina": ["aventura", "naturaleza", "nocturno", "cultural", "gastronomico"],
    "fotografia": ["cultural", "naturaleza", "nocturno", "gastronomico", "aventura"],
}


class RecomendadorReglas(RecomendadorTours):
    """Respaldo sin modelo: ordena los tipos por el interés del grupo y deja decidir a las reglas.
    No hay probabilidades, así que la confianza es 0 y la respuesta lo dice (respaldo=True)."""

    def sugerir(self, solicitud):
        orden = ORDEN_POR_INTERES.get(solicitud["interes"], ORDEN_POR_INTERES["historia"])
        return _decidir([(tipo, 0.0) for tipo in orden], solicitud, respaldo=True)


def ia_caida() -> bool:
    """Simula que los modelos no responden, para probar el respaldo:
    TOURS_IA_CAIDA=1 python manage.py runserver"""
    return os.environ.get("TOURS_IA_CAIDA") == "1"


def sugerir_con_respaldo(solicitud: dict) -> Sugerencia:
    """Lo que usan las vistas: el árbol si funciona y, si falla, el respaldo por reglas.
    Si el .joblib falta, obtener_recomendador() falla y no se guarda en caché, así que en
    cuanto el archivo vuelva, la siguiente petición usa el modelo otra vez."""
    try:
        if ia_caida():
            raise RuntimeError("modelo de tours no disponible (TOURS_IA_CAIDA=1)")
        return obtener_recomendador().sugerir(solicitud)
    except Exception:
        logger.exception("El recomendador falló; se usa el respaldo por reglas")
        return RecomendadorReglas().sugerir(solicitud)


@lru_cache(maxsize=1)
def obtener_recomendador() -> RecomendadorTours:
    return RecomendadorArbol()
