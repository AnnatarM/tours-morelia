"""Pruebas de la API: python manage.py test tours"""

import io
import json

from django.core.management import call_command
from django.test import TestCase

from .models import Reserva, Tour
from .planes import crear_plan
from .reglas import motivo_de_rechazo

SOLICITUD = {
    "num_personas": 4, "edad_minima": 22, "edad_maxima": 30, "presupuesto_mxn": 900,
    "horas_disponibles": 5, "hora_inicio": 9, "movilidad_reducida": 0,
    "nivel_actividad": "alto", "interes": "adrenalina", "clima": "despejado", "tipo_grupo": "amigos",
}


class ReglasTest(TestCase):
    def test_aventura_no_se_opera_con_lluvia(self):
        self.assertEqual(motivo_de_rechazo("aventura", {**SOLICITUD, "clima": "lluvia"}),
                         "no se opera con lluvia")

    def test_nocturno_requiere_salir_de_noche(self):
        self.assertIsNotNone(motivo_de_rechazo("nocturno", SOLICITUD))
        self.assertIsNone(motivo_de_rechazo("nocturno", {**SOLICITUD, "hora_inicio": 20}))

    def test_plan_calcula_guias_por_grupo(self):
        self.assertEqual(crear_plan("aventura").preparar({**SOLICITUD, "num_personas": 11})["guias"], 3)


class ApiTest(TestCase):
    @classmethod
    def setUpTestData(cls):
        call_command("sembrar", stdout=io.StringIO())

    def _post(self, url, datos):
        return self.client.post(url, json.dumps(datos), content_type="application/json")

    def test_catalogo_lista_y_filtra(self):
        todos = self.client.get("/tours/catalogo/").json()
        self.assertEqual(todos["total"], Tour.objects.count())
        nocturnos = self.client.get("/tours/catalogo/?tipo=nocturno").json()
        self.assertTrue(nocturnos["total"] > 0)
        self.assertTrue(all(t["tipo"] == "nocturno" for t in nocturnos["tours"]))
        busqueda = self.client.get("/tours/catalogo/?q=mezcal").json()
        self.assertTrue(all("mezcal" in t["nombre"].lower() for t in busqueda["tours"]))

    def test_detalle_y_404(self):
        tour = Tour.objects.first()
        self.assertEqual(self.client.get(f"/tours/catalogo/{tour.id}/").json()["cupo"], tour.cupo)
        self.assertEqual(self.client.get("/tours/catalogo/9999/").status_code, 404)

    def test_opciones(self):
        datos = self.client.get("/tours/opciones/").json()
        self.assertIn("clima", datos["opciones"])
        self.assertIn("num_personas", datos["campos_numericos"])

    def test_recomendar_dia_despejado(self):
        r = self._post("/tours/recomendar/", SOLICITUD)
        self.assertEqual(r.status_code, 200)
        datos = r.json()
        self.assertEqual(datos["tipo"], "aventura")
        self.assertFalse(datos["corregido"])
        self.assertIn("guias", datos["plan"])
        self.assertTrue(all(t["tipo"] == "aventura" for t in datos["tours_sugeridos"]))

    def test_recomendar_con_lluvia_corrige(self):
        datos = self._post("/tours/recomendar/", {**SOLICITUD, "clima": "lluvia"}).json()
        self.assertNotEqual(datos["tipo"], "aventura")
        self.assertTrue(datos["corregido"])
        self.assertEqual(datos["preferido_modelo"], "aventura")

    def test_recomendar_valida(self):
        sin_campo = {k: v for k, v in SOLICITUD.items() if k != "clima"}
        self.assertEqual(self._post("/tours/recomendar/", sin_campo).json()["campos"], ["clima"])
        self.assertEqual(self._post("/tours/recomendar/", {**SOLICITUD, "clima": "nieve"}).status_code, 400)
        self.assertEqual(self._post("/tours/recomendar/", {**SOLICITUD, "edad_minima": 50}).status_code, 400)
        r = self.client.post("/tours/recomendar/", "no es json", content_type="application/json")
        self.assertEqual(r.status_code, 400)

    def test_reserva_y_consulta_por_folio(self):
        tour = Tour.objects.filter(tipo="aventura").first()
        r = self._post("/tours/reservas/", {"cliente": "Ana", "tour_id": tour.id, "solicitud": SOLICITUD})
        self.assertEqual(r.status_code, 201)
        reserva = r.json()
        self.assertEqual(reserva["total_mxn"], tour.precio_mxn * 4)
        self.assertEqual(reserva["recomendacion"]["tipo"], "aventura")

        consulta = self.client.get(f"/tours/reservas/{reserva['folio'].lower()}/")
        self.assertEqual(consulta.json()["folio"], reserva["folio"])
        self.assertEqual(self.client.get("/tours/reservas/NOEXISTE/").status_code, 404)

    def test_reserva_rechaza_exceso_de_cupo_y_cliente_vacio(self):
        tour = Tour.objects.order_by("cupo").first()
        exceso = {**SOLICITUD, "num_personas": tour.cupo + 1}
        self.assertEqual(self._post("/tours/reservas/", {"cliente": "Ana", "tour_id": tour.id,
                                                         "solicitud": exceso}).status_code, 400)
        self.assertEqual(self._post("/tours/reservas/", {"cliente": " ", "tour_id": tour.id,
                                                         "solicitud": SOLICITUD}).status_code, 400)
        self.assertEqual(Reserva.objects.count(), 0)
