"""Asistente del comprador: entiende la pregunta y responde con datos del sistema.

- El clasificador (modelo_asistente.joblib) solo dice la intención.
- Las preguntas de políticas se contestan con el corpus (tours/corpus/*.md).
- Los datos vivos (reservas, catálogo) llegan por una FuenteDeDatos que inyecta la vista.
- El asistente NO decide el tipo de tour: eso es del recomendador (modelo + reglas). Para
  explicar una recomendación lee la que el servidor ya guardó con la reserva.
- Si el clasificador falla, _sin_clasificador() sigue atendiendo folios y preguntas del corpus.
"""

import logging
import re
import unicodedata
from abc import ABC, abstractmethod
from dataclasses import dataclass, field
from functools import lru_cache
from pathlib import Path
from typing import Protocol

import joblib
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity

from .recomendador import ia_caida
from .texto import preparar_texto, sacar_folio

logger = logging.getLogger(__name__)

AQUI = Path(__file__).resolve().parent
RUTA_MODELO = AQUI / "modelo" / "modelo_asistente.joblib"
RUTA_CORPUS = AQUI / "corpus"

# Por debajo de esta probabilidad el asistente pide que reformulen en lugar de adivinar.
CONFIANZA_MINIMA = 0.30
# Por debajo de esta similitud el corpus no tiene la respuesta y se dice así (calibrado con
# ml/asistente/evaluar_corpus.py: la respuesta correcta más baja da 0.27).
SIMILITUD_MINIMA = 0.22

NOMBRES_TIPO = {"cultural": "cultural", "gastronomico": "gastronómico", "naturaleza": "de naturaleza",
                "aventura": "de aventura", "nocturno": "nocturno"}


# --- Clasificador de intenciones (Adapter sobre el .joblib) ---

@dataclass(frozen=True)
class Intencion:
    nombre: str
    confianza: float


class ClasificadorIntenciones(ABC):
    @abstractmethod
    def clasificar(self, texto: str) -> Intencion:
        pass


class ClasificadorJoblib(ClasificadorIntenciones):
    """El modelo responde clases y probabilidades; el asistente solo entiende Intencion."""

    def __init__(self, ruta=RUTA_MODELO):
        self._ruta = ruta
        self._modelo = None

    def clasificar(self, texto):
        # Se carga al primer uso: si el archivo falta, falla esta pregunta (y el asistente usa su
        # respaldo), pero en cuanto el archivo vuelva, la siguiente pregunta ya lo carga.
        if self._modelo is None:
            self._modelo = joblib.load(self._ruta)
        probabilidades = self._modelo.predict_proba([preparar_texto(texto)])[0]
        mejor = probabilidades.argmax()
        return Intencion(str(self._modelo.classes_[mejor]), round(float(probabilidades[mejor]), 3))


# --- Recuperación sobre el corpus ---

@dataclass(frozen=True)
class Fragmento:
    documento: str
    seccion: str
    texto: str

    @property
    def fuente(self) -> str:
        return f"{self.documento} — {self.seccion}"


def partir_documento(ruta: Path) -> list[Fragmento]:
    """Un fragmento por sección '## ' (la regla de chunking de la actividad del corpus)."""
    lineas = ruta.read_text(encoding="utf-8").splitlines()
    titulo = next((l[2:].strip() for l in lineas if l.startswith("# ")), ruta.stem)
    fragmentos, seccion, cuerpo = [], None, []
    for linea in lineas + ["## "]:
        if linea.startswith("## "):
            if seccion and cuerpo:
                fragmentos.append(Fragmento(titulo, seccion, " ".join(cuerpo)))
            seccion, cuerpo = linea[3:].strip(), []
        elif seccion and linea.strip():
            cuerpo.append(linea.strip())
    return fragmentos


# Palabras que no ayudan a encontrar la sección ("de", "que", "puedo"...).
PALABRAS_VACIAS = set("""a al algo ante con contra de del desde donde el ella en entre es esta este esto hay
la las le les lo los me mi mis muy no nos o para pero por que se si sin sobre su sus te tu un una uno y ya yo
puedo puede pueden quiero tengo tiene ir va van hacer hago como cual cuando cuanto cuantos ser estan""".split())
# Cómo pregunta la gente frente a cómo está escrito el corpus.
SINONIMOS = {
    "hijo": "menores edad", "hija": "menores edad", "nino": "menores edad", "ninos": "menores edad",
    "bebe": "menores edad", "anos": "edad", "mayores": "mayores edad", "abuelo": "mayores edad",
    "abuela": "mayores edad", "perro": "mascota", "gato": "mascota", "paga": "pago", "pagar": "pago",
    "tarjeta": "pago", "efectivo": "pago", "ropa": "llevar", "pongo": "llevar", "llueve": "lluvia",
    "lloviendo": "lluvia", "devuelven": "reembolso", "dinero": "reembolso", "silla": "movilidad",
    "ruedas": "movilidad", "discapacidad": "movilidad", "sale": "salida", "salen": "salida",
    "hora": "horario", "noche": "nocturnos", "tirolesa": "aventura", "tirolesas": "aventura",
    "alergico": "alergias", "gluten": "alergias", "tarde": "tarde espera", "fecha": "fecha cambio",
}


# Terminaciones que se quitan para comparar raíces (de la más larga a la más corta).
TERMINACIONES = ("amientos", "imientos", "amiento", "imiento", "aciones", "acion", "mente", "ando", "iendo",
                 "ados", "idos", "ado", "ido", "ar", "er", "ir", "os", "as", "es", "o", "a", "e", "s")


def raiz(palabra: str) -> str:
    """Recorte sencillo: "llevar", "llevo" y "lleve" quedan en "llev"."""
    for terminacion in TERMINACIONES:
        if palabra.endswith(terminacion) and len(palabra) - len(terminacion) >= 3:
            return palabra[: -len(terminacion)]
    return palabra


def palabras_clave(texto: str) -> list[str]:
    """Sin acentos, sin palabras vacías, con sinónimos y reducidas a su raíz."""
    claves = []
    for palabra in re.findall(r"\w+", _sin_acentos(texto)):
        if palabra in PALABRAS_VACIAS or palabra.isdigit():
            continue
        claves.append(raiz(palabra))
        claves.extend(raiz(s) for s in SINONIMOS.get(palabra, "").split())
    return claves


class BuscadorCorpus:
    def __init__(self, carpeta=RUTA_CORPUS):
        self.fragmentos = [f for ruta in sorted(carpeta.glob("*.md")) for f in partir_documento(ruta)]
        self._vectorizador = TfidfVectorizer(tokenizer=palabras_clave, lowercase=False, token_pattern=None,
                                             sublinear_tf=True)
        # El título de la sección pesa más (se repite) y el del documento ayuda a desempatar:
        # "punto de encuentro" debe caer en Puntos de encuentro y no en Pagos.
        self._matriz = self._vectorizador.fit_transform(
            [f"{f.documento} {f.seccion} {f.seccion} {f.seccion} {f.texto}" for f in self.fragmentos])

    def buscar(self, pregunta: str) -> tuple[Fragmento | None, float]:
        similitudes = cosine_similarity(self._vectorizador.transform([pregunta]), self._matriz)[0]
        mejor = similitudes.argmax()
        return self.fragmentos[mejor], round(float(similitudes[mejor]), 3)


# --- Datos vivos: los pone la vista (Django); aquí solo se describe qué se necesita ---

class FuenteDeDatos(Protocol):
    def buscar_reserva(self, folio: str) -> dict | None: ...
    def buscar_tours(self, tipo: str | None = None, texto: str | None = None,
                     baratos: bool = False) -> list[dict]: ...


@dataclass
class Respuesta:
    respuesta: str
    intencion: str = ""
    confianza: float = 0.0
    folio: str | None = None
    reserva: dict | None = None
    tours: list = field(default_factory=list)
    fuente: str | None = None
    accion: str | None = None  # "abrir_recomendar": la app ofrece ir a la pantalla del recomendador

    def como_dict(self) -> dict:
        return self.__dict__.copy()


def _sin_acentos(texto: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", texto.lower()) if unicodedata.category(c) != "Mn")


PALABRAS_TIPO = {
    "nocturno": ["noche", "nocturn", "leyenda", "iluminad"],
    "aventura": ["aventura", "tirolesa", "rappel", "bici", "bicicleta", "ciclis", "canon", "adrenalina"],
    "naturaleza": ["naturaleza", "bosque", "sender", "mariposa", "aves", "termal", "azufres", "quinceo"],
    "gastronomico": ["comida", "gastronom", "comer", "antojit", "cocin", "dulce", "mercado", "ate"],
    "cultural": ["cultur", "histor", "museo", "convento", "centro", "tranvia", "patzcuaro", "janitzio"],
}
# Palabras que apuntan a un tour concreto: se buscan por nombre en el catálogo.
PALABRAS_TOUR = {"mezcal": "mezcal", "mariposa": "mariposa", "patzcuaro": "Pátzcuaro", "janitzio": "Janitzio",
                 "azufres": "Azufres", "tranvia": "Tranvía", "leyenda": "Leyendas", "tirolesa": "Tirolesas",
                 "quinceo": "Quinceo", "aves": "aves", "ates": "ates"}


def _detectar(texto: str) -> tuple[str | None, str | None, bool]:
    t = _sin_acentos(texto)
    palabras = set(t.replace("?", " ").replace(",", " ").split())
    nombre = next((v for k, v in PALABRAS_TOUR.items() if k in t), None)
    tipo = next((tipo for tipo, claves in PALABRAS_TIPO.items()
                 if any(c in palabras or (len(c) > 4 and c in t) for c in claves)), None)
    baratos = any(p in t for p in ("barat", "econom", "menos", "precio bajo"))
    return tipo, nombre, baratos


# --- Una respuesta por intención ---

class Asistente:
    def __init__(self, clasificador: ClasificadorIntenciones, corpus: BuscadorCorpus):
        self.clasificador = clasificador
        self.corpus = corpus
        self._manejadores = {
            "saludo": self._saludo,
            "despedida": self._despedida,
            "consultar_folio": self._consultar_folio,
            "por_que_tipo": self._por_que_tipo,
            "pedir_recomendacion": self._pedir_recomendacion,
            "buscar_tour": self._buscar_tour,
            "pregunta_politicas": self._pregunta_politicas,
            "fuera_de_dominio": self._fuera_de_dominio,
        }

    def responder(self, texto: str, datos: FuenteDeDatos) -> Respuesta:
        texto = (texto or "").strip()
        if not texto:
            return Respuesta("Escríbeme tu pregunta: puedo buscar tu reserva por folio, mostrarte tours "
                             "o explicarte nuestras políticas.", intencion="vacio")
        folio = sacar_folio(texto)
        try:
            if ia_caida():
                raise RuntimeError("clasificador no disponible (TOURS_IA_CAIDA=1)")
            intencion = self.clasificador.clasificar(texto)
        except Exception:
            logger.exception("El clasificador de intenciones falló; se usa el respaldo")
            return self._sin_clasificador(texto, folio, datos)
        # Un folio y nada más ("3FA9C21B") es una consulta, aunque el modelo dude.
        if folio and len(texto.split()) == 1:
            intencion = Intencion("consultar_folio", 1.0)
        if intencion.confianza < CONFIANZA_MINIMA:
            return Respuesta("No estoy seguro de haber entendido. Puedes preguntarme por tu reserva "
                             "(con tu folio), por los tours que hay, o por qué llevar, el clima y las "
                             "cancelaciones.", intencion="no_entendi", confianza=intencion.confianza, folio=folio)
        manejador = self._manejadores.get(intencion.nombre, self._fuera_de_dominio)
        r = manejador(texto, folio, datos)
        r.intencion, r.confianza, r.folio = intencion.nombre, intencion.confianza, r.folio or folio
        return r

    def _sin_clasificador(self, texto, folio, datos):
        """Respaldo cuando el modelo de intenciones no responde: lo que no necesita al modelo sigue
        funcionando (consulta por folio con datos de la base y búsqueda en el corpus)."""
        if folio:
            r = self._consultar_folio(texto, folio, datos)
            r.intencion = "consultar_folio"
        else:
            fragmento, similitud = self.corpus.buscar(texto)
            if similitud >= SIMILITUD_MINIMA:
                r = Respuesta(fragmento.texto, fuente=fragmento.fuente, intencion="respaldo_corpus")
            else:
                r = Respuesta("Ahora mismo no puedo entender preguntas libres. Puedo buscar tu "
                              "reserva si me escribes tu folio, o puedes usar las secciones "
                              "Recomendar, Catálogo y Mi reserva.", intencion="no_disponible")
        r.folio = r.folio or folio
        return r

    # Cada manejador arma el texto y los datos; la intención y la confianza las pone responder().

    def _saludo(self, texto, folio, datos):
        return Respuesta("¡Hola! Soy el asistente de Tours Morelia. Puedo consultar tu reserva con "
                                "tu folio, explicarte por qué te salió una recomendación, mostrarte tours "
                                "o resolver dudas de clima, qué llevar y cancelaciones.")

    def _despedida(self, texto, folio, datos):
        return Respuesta("¡Con gusto! Que disfrutes Morelia. Si necesitas algo más, aquí estoy.")

    def _fuera_de_dominio(self, texto, folio, datos):
        return Respuesta("Eso se sale de lo que puedo responder: solo sé de los tours de Morelia, "
                                "tus reservas y nuestras políticas. ¿Te ayudo con algo de eso?")

    def _pedir_recomendacion(self, texto, folio, datos):
        return Respuesta("Para recomendarte un tour necesito los datos del grupo (personas, edades, "
                                "presupuesto, horario, clima, intereses). Esa decisión la toma el "
                                "recomendador del sistema con el modelo y las reglas de la agencia, no yo: "
                                "llena el formulario en Recomendar y te mostrará el tipo de tour, la "
                                "confianza y los tours que te quedan.", accion="abrir_recomendar")

    def _consultar_folio(self, texto, folio, datos):
        if not folio:
            return Respuesta("Pásame tu folio (8 letras y números, por ejemplo 3FA9C21B) y te digo "
                                    "cómo va tu reserva.")
        reserva = datos.buscar_reserva(folio)
        if not reserva:
            return Respuesta(f"No encontré el folio {folio}. Revisa que esté bien escrito; lo "
                                    "recibiste al confirmar tu reserva.")
        tour = reserva["tour"]
        punto = f" El punto de encuentro es {reserva['punto_encuentro']}." if reserva.get("punto_encuentro") else ""
        return Respuesta(f"Tu reserva {folio} está {reserva['estado']}: {tour['nombre']}, a nombre de "
                                f"{reserva['cliente']}, para {reserva['solicitud']['num_personas']:g} "
                                f"persona(s). Sale a las {tour['hora_salida']}:00 y el total es "
                                f"${reserva['total_mxn']:,}.{punto}", reserva=reserva)

    def _por_que_tipo(self, texto, folio, datos):
        if not folio:
            fragmento, _ = self.corpus.buscar("por qué el sistema me recomendó ese tipo de tour")
            return Respuesta(f"{fragmento.texto} Si me das tu folio, te explico la recomendación "
                                    "exacta que se guardó con tu reserva.", fuente=fragmento.fuente)
        reserva = datos.buscar_reserva(folio)
        if not reserva:
            return Respuesta(f"No encontré el folio {folio}, así que no puedo ver su recomendación.")
        rec = reserva["recomendacion"]
        tipo = NOMBRES_TIPO.get(rec["tipo"], rec["tipo"])
        partes = [f"Para tu reserva {folio}, el recomendador del servidor eligió un tour {tipo} "
                  f"con una confianza de {rec['confianza']:.0%}."]
        if rec["corregido"]:
            partes.append(f"Las reglas de la agencia ajustaron la sugerencia: {rec['motivo']}.")
        descartados = [f"{NOMBRES_TIPO.get(f['tipo'], f['tipo'])} ({f['rechazo']})"
                       for f in rec["ranking"] if not f["posible"]]
        if descartados:
            partes.append("Se descartó: " + "; ".join(descartados) + ".")
        return Respuesta(" ".join(partes), reserva=reserva)

    def _buscar_tour(self, texto, folio, datos):
        tipo, nombre, baratos = _detectar(texto)
        tours = datos.buscar_tours(texto=nombre) if nombre else []
        if not tours:
            tours = datos.buscar_tours(tipo=tipo, baratos=baratos)
        if not tours:
            return Respuesta("No encontré tours con eso. Revisa el catálogo completo en la sección Catálogo.")
        tours = tours[:5]
        lista = "; ".join(f"{t['nombre']} (${t['precio_mxn']}, sale {t['hora_salida']}:00)" for t in tours)
        que = f"tours {NOMBRES_TIPO[tipo]}" if tipo and not nombre else "opciones"
        return Respuesta(f"Estas son algunas {que}: {lista}. Tócalos para ver el detalle.", tours=tours)

    def _pregunta_politicas(self, texto, folio, datos):
        fragmento, similitud = self.corpus.buscar(texto)
        if similitud < SIMILITUD_MINIMA:
            return Respuesta("No tengo esa información en nuestras políticas. Para no darte un dato "
                                    "equivocado, consúltalo con la agencia.")
        return Respuesta(fragmento.texto, fuente=fragmento.fuente)


@lru_cache(maxsize=1)
def obtener_asistente() -> Asistente:
    return Asistente(ClasificadorJoblib(), BuscadorCorpus())
