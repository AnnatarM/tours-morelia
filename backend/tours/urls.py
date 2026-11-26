from django.urls import path

from . import views

urlpatterns = [
    path("catalogo/", views.catalogo, name="catalogo"),
    path("catalogo/<int:tour_id>/", views.tour_detalle, name="tour_detalle"),
    path("opciones/", views.opciones, name="opciones"),
    path("recomendar/", views.recomendar, name="recomendar"),
    path("reservas/", views.registrar_reserva, name="registrar_reserva"),
    path("reservas/<str:folio>/", views.reserva_por_folio, name="reserva_por_folio"),
    path("asistente/", views.asistente, name="asistente"),
]
