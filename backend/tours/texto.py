"""Preparación del texto del comprador. La usan el entrenamiento (ml/asistente/)
y el servidor, para que el modelo vea el texto igual en los dos lados.

No depende de Django."""

import re

# Folio de reserva: 8 caracteres hexadecimales (ver models.nuevo_folio), con al menos un dígito
# para no confundir palabras como "cafecafe".
FOLIO = re.compile(r"\b(?=[0-9a-f]*\d)[0-9a-f]{8}\b", re.IGNORECASE)

# El folio concreto no le dice nada al clasificador; solo importa que haya uno.
MARCA_FOLIO = "codigofolio"


def sacar_folio(texto: str) -> str | None:
    m = FOLIO.search(texto or "")
    return m.group(0).upper() if m else None


def preparar_texto(texto: str) -> str:
    return FOLIO.sub(MARCA_FOLIO, (texto or "").strip().lower())
