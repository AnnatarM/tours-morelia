"""Pruebas de la API: python manage.py test tours"""

import io
import json
import os
from unittest import mock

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


class TextoTest(TestCase):
    def test_sacar_folio(self):
        from .texto import preparar_texto, sacar_folio
        self.assertEqual(sacar_folio("mi reserva es 3fa9c21b gracias"), "3FA9C21B")
        self.assertIsNone(sacar_folio("me gusta el cafecafe"))  # sin dígitos no es folio
        self.assertIsNone(sacar_folio("hola"))
        self.assertEqual(preparar_texto("Folio 3FA9C21B"), "folio codigofolio")


class AsistenteTest(TestCase):
    @classmethod
    def setUpTestData(cls):
        call_command("sembrar", stdout=io.StringIO())

    def _preguntar(self, mensaje):
        r = self.client.post("/tours/asistente/", json.dumps({"mensaje": mensaje}),
                             content_type="application/json")
        self.assertEqual(r.status_code, 200)
        return r.json()

    def _reservar_con_lluvia(self):
        tour = Tour.objects.filter(tipo="gastronomico").first()
        r = self.client.post("/tours/reservas/", json.dumps(
            {"cliente": "Ana", "tour_id": tour.id, "solicitud": {**SOLICITUD, "clima": "lluvia"}}),
            content_type="application/json")
        return r.json()["folio"]

    def test_responde_siempre_intencion_y_respuesta(self):
        for mensaje in ["hola", "gracias", "que pasa si llueve", "quien gano el mundial"]:
            datos = self._preguntar(mensaje)
            self.assertTrue(datos["intencion"])
            self.assertTrue(datos["respuesta"])
        self.assertEqual(self._preguntar("hola")["intencion"], "saludo")
        self.assertEqual(self._preguntar("quien gano el mundial")["intencion"], "fuera_de_dominio")

    def test_consulta_por_folio_con_datos_reales(self):
        folio = self._reservar_con_lluvia()
        datos = self._preguntar(f"donde esta mi reserva {folio.lower()}")
        self.assertEqual(datos["intencion"], "consultar_folio")
        self.assertEqual(datos["folio"], folio)
        self.assertEqual(datos["reserva"]["cliente"], "Ana")
        self.assertIn("Ana", datos["respuesta"])
        # Solo el folio también es una consulta.
        self.assertEqual(self._preguntar(folio)["intencion"], "consultar_folio")

    def test_folio_inexistente_no_inventa(self):
        datos = self._preguntar("donde esta mi reserva 1234ABCD")
        self.assertIsNone(datos["reserva"])
        self.assertIn("No encontré el folio 1234ABCD", datos["respuesta"])

    def test_por_que_lee_la_recomendacion_guardada(self):
        folio = self._reservar_con_lluvia()
        guardada = Reserva.objects.get(folio=folio)
        datos = self._preguntar(f"por que me salio ese tour en el folio {folio}")
        self.assertEqual(datos["intencion"], "por_que_tipo")
        self.assertEqual(datos["reserva"]["recomendacion"]["tipo"], guardada.tipo_recomendado)
        self.assertIn("gastronómico", datos["respuesta"])
        self.assertIn("no se opera con lluvia", datos["respuesta"])

    def test_no_decide_el_tipo_de_tour(self):
        datos = self._preguntar("somos 4 amigos que tour nos conviene")
        self.assertEqual(datos["intencion"], "pedir_recomendacion")
        self.assertEqual(datos["accion"], "abrir_recomendar")
        self.assertEqual(datos["tours"], [])
        self.assertNotIn("tipo", datos)

    def test_busca_tours_en_el_catalogo(self):
        datos = self._preguntar("hay tours en la noche")
        self.assertEqual(datos["intencion"], "buscar_tour")
        self.assertTrue(datos["tours"])
        self.assertTrue(all(t["tipo"] == "nocturno" for t in datos["tours"]))

    def test_politicas_desde_el_corpus(self):
        datos = self._preguntar("que pasa si llueve")
        self.assertEqual(datos["intencion"], "pregunta_politicas")
        self.assertIn("Lluvia", datos["fuente"])
        sin_dato = self._preguntar("tienen estacionamiento para el tour")
        self.assertIsNone(sin_dato["fuente"])

    def test_valida_la_peticion(self):
        url = "/tours/asistente/"
        self.assertEqual(self.client.post(url, "no es json", content_type="application/json").status_code, 400)
        self.assertEqual(self.client.post(url, "{}", content_type="application/json").status_code, 400)
        largo = json.dumps({"mensaje": "a" * 501})
        self.assertEqual(self.client.post(url, largo, content_type="application/json").status_code, 400)
        self.assertEqual(self._preguntar("   ")["intencion"], "vacio")


class RespaldoTest(TestCase):
    """Si el modelo no responde, la plataforma sigue funcionando (como el fallback de la IA en clase)."""

    @classmethod
    def setUpTestData(cls):
        call_command("sembrar", stdout=io.StringIO())

    def _post(self, url, datos):
        return self.client.post(url, json.dumps(datos), content_type="application/json")

    def _ia_caida(self):
        return mock.patch.dict(os.environ, {"TOURS_IA_CAIDA": "1"})

    def test_recomienda_con_reglas_si_el_modelo_falla(self):
        lluvia = {**SOLICITUD, "clima": "lluvia"}
        with self._ia_caida(), self.assertLogs("tours.recomendador", "ERROR"):
            r = self._post("/tours/recomendar/", lluvia)
        self.assertEqual(r.status_code, 200)
        datos = r.json()
        self.assertTrue(datos["respaldo"])
        self.assertEqual(datos["confianza"], 0.0)
        # Interés adrenalina: aventura y naturaleza no salen con lluvia, nocturno no a las 9:00.
        self.assertEqual(datos["tipo"], "cultural")
        self.assertEqual(datos["preferido_modelo"], "aventura")
        self.assertIn("respaldo", datos["motivo"])
        self.assertTrue(datos["tours_sugeridos"])
        self.assertIsNotNone(datos["plan"])

    def test_respaldo_si_falta_el_archivo_del_modelo(self):
        with mock.patch("tours.recomendador.obtener_recomendador",
                        side_effect=FileNotFoundError("modelo_tours.joblib")),                 self.assertLogs("tours.recomendador", "ERROR"):
            datos = self._post("/tours/recomendar/", SOLICITUD).json()
        self.assertTrue(datos["respaldo"])
        self.assertEqual(datos["tipo"], "aventura")  # despejado: el interés manda

    def test_reserva_con_el_modelo_caido_y_se_recupera(self):
        tour = Tour.objects.filter(tipo="cultural").first()
        with self._ia_caida(), self.assertLogs("tours.recomendador", "ERROR"):
            r = self._post("/tours/reservas/", {"cliente": "Luis", "tour_id": tour.id,
                                                "solicitud": {**SOLICITUD, "clima": "lluvia"}})
        self.assertEqual(r.status_code, 201)
        self.assertEqual(Reserva.objects.get(folio=r.json()["folio"]).tipo_recomendado, "cultural")
        # Sin la simulación vuelve a responder el árbol.
        self.assertFalse(self._post("/tours/recomendar/", SOLICITUD).json()["respaldo"])

    def test_asistente_sin_clasificador(self):
        tour = Tour.objects.first()
        folio = self._post("/tours/reservas/", {"cliente": "Eva", "tour_id": tour.id,
                                                "solicitud": SOLICITUD}).json()["folio"]
        with self._ia_caida(), self.assertLogs("tours.asistente", "ERROR"):
            por_folio = self._post("/tours/asistente/", {"mensaje": f"mi reserva {folio}"}).json()
            politica = self._post("/tours/asistente/", {"mensaje": "que pasa si llueve"}).json()
            otra = self._post("/tours/asistente/", {"mensaje": "quien gano el mundial"}).json()
        self.assertEqual(por_folio["intencion"], "consultar_folio")
        self.assertEqual(por_folio["reserva"]["cliente"], "Eva")
        self.assertEqual(politica["intencion"], "respaldo_corpus")
        self.assertIn("Lluvia", politica["fuente"])
        self.assertEqual(otra["intencion"], "no_disponible")
