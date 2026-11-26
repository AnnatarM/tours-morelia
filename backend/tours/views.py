"""Vistas delgadas: leen, validan y delegan. No saben de árboles ni de probabilidades."""

import json

from django.db.models import Q
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.views.decorators.http import require_GET, require_http_methods, require_POST

from .asistente import obtener_asistente
from .models import Reserva, Tour
from .planes import crear_plan
from .recomendador import CAMPOS, CAMPOS_NUMERICOS, OPCIONES, obtener_recomendador


def _json(datos, status=200):
    return JsonResponse(datos, status=status, json_dumps_params={"ensure_ascii": False})


def _leer_json(request):
    try:
        cuerpo = json.loads(request.body or b"{}")
    except json.JSONDecodeError:
        return None
    return cuerpo if isinstance(cuerpo, dict) else None


def validar_solicitud(datos):
    """Devuelve (solicitud_limpia, None) o (None, error). Se valida en el backend
    porque cualquiera puede mandar una petición sin pasar por la app."""
    if not isinstance(datos, dict):
        return None, {"error": "la solicitud debe ser un objeto JSON"}
    faltantes = [c for c in CAMPOS if c not in datos]
    if faltantes:
        return None, {"error": "faltan campos", "campos": faltantes}

    s = {}
    for campo in CAMPOS_NUMERICOS:
        try:
            s[campo] = float(datos[campo])
        except (TypeError, ValueError):
            return None, {"error": f"el campo {campo} debe ser un número"}
    for campo, opciones in OPCIONES.items():
        if datos[campo] not in opciones:
            return None, {"error": f"valor no válido en {campo}", "opciones": opciones}
        s[campo] = datos[campo]

    if s["num_personas"] < 1 or not 0 <= s["hora_inicio"] <= 23:
        return None, {"error": "num_personas debe ser al menos 1 y hora_inicio entre 0 y 23"}
    if s["edad_minima"] > s["edad_maxima"]:
        return None, {"error": "edad_minima no puede ser mayor que edad_maxima"}
    s["movilidad_reducida"] = 1 if s["movilidad_reducida"] else 0
    return s, None


def _tours_sugeridos(tipo, s):
    """Tours del catálogo del tipo recomendado; primero los que caben en presupuesto y tiempo."""
    del_tipo = Tour.objects.filter(tipo=tipo)
    caben = del_tipo.filter(precio_mxn__lte=s["presupuesto_mxn"],
                            duracion_horas__lte=s["horas_disponibles"])
    return [t.resumen() for t in (caben if caben.exists() else del_tipo)]


@require_GET
def catalogo(request):
    tours = Tour.objects.all()
    q = request.GET.get("q", "").strip()
    if q:
        tours = tours.filter(Q(nombre__icontains=q) | Q(descripcion__icontains=q) | Q(tipo__icontains=q))
    tipo = request.GET.get("tipo", "").strip()
    if tipo:
        tours = tours.filter(tipo=tipo)
    return _json({"total": tours.count(), "tours": [t.resumen() for t in tours]})


@require_GET
def tour_detalle(request, tour_id):
    tour = Tour.objects.filter(pk=tour_id).first()
    if not tour:
        return _json({"error": "tour no encontrado"}, 404)
    return _json(tour.detalle())


@require_GET
def opciones(request):
    """Lo que el formulario necesita saber para armarse."""
    return _json({"campos_numericos": CAMPOS_NUMERICOS, "opciones": OPCIONES})


@csrf_exempt
@require_POST
def recomendar(request):
    cuerpo = _leer_json(request)
    if cuerpo is None:
        return _json({"error": "el cuerpo debe ser JSON"}, 400)
    solicitud, error = validar_solicitud(cuerpo)
    if error:
        return _json(error, 400)

    sugerencia = obtener_recomendador().sugerir(solicitud)
    return _json({
        **sugerencia.como_dict(),
        "plan": crear_plan(sugerencia.tipo).preparar(solicitud),
        "tours_sugeridos": _tours_sugeridos(sugerencia.tipo, solicitud),
    })


@csrf_exempt
@require_http_methods(["POST"])
def registrar_reserva(request):
    cuerpo = _leer_json(request)
    if cuerpo is None:
        return _json({"error": "el cuerpo debe ser JSON"}, 400)
    solicitud, error = validar_solicitud(cuerpo.get("solicitud"))
    if error:
        return _json(error, 400)
    cliente = str(cuerpo.get("cliente", "")).strip()
    if not cliente:
        return _json({"error": "falta el nombre del cliente"}, 400)
    tour = Tour.objects.filter(pk=cuerpo.get("tour_id")).first()
    if not tour:
        return _json({"error": "tour no encontrado"}, 404)
    if solicitud["num_personas"] > tour.cupo:
        return _json({"error": f"el tour admite máximo {tour.cupo} personas"}, 400)

    # La recomendación se recalcula aquí: se guarda lo que dice el servidor,
    # no lo que el cliente diga que le salió.
    sugerencia = obtener_recomendador().sugerir(solicitud)
    reserva = Reserva.objects.create(
        cliente=cliente, tour=tour, solicitud=solicitud,
        tipo_recomendado=sugerencia.tipo, confianza=sugerencia.confianza,
        corregido=sugerencia.corregido, motivo=sugerencia.motivo, ranking=sugerencia.ranking,
    )
    return _json(reserva.como_dict(), 201)


@require_GET
def reserva_por_folio(request, folio):
    reserva = Reserva.objects.select_related("tour").filter(folio=folio.upper()).first()
    if not reserva:
        return _json({"error": f"no existe el folio {folio.upper()}"}, 404)
    return _json(reserva.como_dict())


class DatosDelSistema:
    """Lo que el asistente puede consultar de la base. Se le inyecta para que asistente.py
    no dependa de Django (y en las pruebas se pueda cambiar por datos falsos)."""

    def buscar_reserva(self, folio):
        reserva = Reserva.objects.select_related("tour").filter(folio=folio.upper()).first()
        if not reserva:
            return None
        return {**reserva.como_dict(), "punto_encuentro": reserva.tour.punto_encuentro}

    def buscar_tours(self, tipo=None, texto=None, baratos=False):
        tours = Tour.objects.all()
        if texto:
            tours = tours.filter(Q(nombre__icontains=texto) | Q(descripcion__icontains=texto))
        if tipo:
            tours = tours.filter(tipo=tipo)
        if baratos:
            tours = tours.order_by("precio_mxn")
        return [t.resumen() for t in tours]


@csrf_exempt
@require_POST
def asistente(request):
    cuerpo = _leer_json(request)
    if cuerpo is None:
        return _json({"error": "el cuerpo debe ser JSON"}, 400)
    mensaje = cuerpo.get("mensaje")
    if not isinstance(mensaje, str):
        return _json({"error": "falta el mensaje"}, 400)
    if len(mensaje) > 500:
        return _json({"error": "el mensaje no puede pasar de 500 caracteres"}, 400)
    respuesta = obtener_asistente().responder(mensaje, DatosDelSistema())
    return _json(respuesta.como_dict())
