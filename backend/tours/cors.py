"""Permite que Flutter web (otro puerto en el navegador) llame a la API en desarrollo."""

from django.http import HttpResponse


class CorsDesarrollo:
    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        respuesta = HttpResponse() if request.method == "OPTIONS" else self.get_response(request)
        respuesta["Access-Control-Allow-Origin"] = "*"
        respuesta["Access-Control-Allow-Methods"] = "GET, POST, OPTIONS"
        respuesta["Access-Control-Allow-Headers"] = "Content-Type"
        return respuesta
