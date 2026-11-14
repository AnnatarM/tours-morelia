"""Recomendador de tipo de tour: el modelo propone, las reglas del negocio deciden.

El modelo habla de clases y probabilidades; el resto de la plataforma solo
entiende una Sugerencia. RecomendadorArbol es el adaptador entre los dos.
"""

from abc import ABC, abstractmethod
from dataclasses import asdict, dataclass, field
from functools import lru_cache
from pathlib import Path

import joblib
import pandas as pd

from .reglas import RESPALDO, motivo_de_rechazo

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

        for fila in ranking:
            if fila["posible"]:
                tipo = fila["tipo"]
                motivo = f"árbol de decisión, confianza {fila['probabilidad']:.0%}"
                if tipo != preferido:
                    motivo += (f"; el modelo prefería {preferido}, pero las reglas lo "
                               f"descartaron: {ranking[0]['rechazo']}")
                return Sugerencia(tipo, fila["probabilidad"], tipo != preferido,
                                  preferido, motivo, ranking)

        return Sugerencia(RESPALDO, 0.0, True, preferido,
                          "ningún tipo sugerido era posible; se ofrece el recorrido de respaldo",
                          ranking)


@lru_cache(maxsize=1)
def obtener_recomendador() -> RecomendadorTours:
    return RecomendadorArbol()
