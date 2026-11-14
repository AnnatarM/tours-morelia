"""Carga el catálogo de prueba: python manage.py sembrar"""

from django.core.management.base import BaseCommand

from tours.models import Tour

# nombre, tipo, descripción, precio, duración, hora de salida, punto de encuentro, cupo
TOURS = [
    ("Centro Histórico a pie", "cultural", "Catedral, Palacio de Gobierno y Acueducto con guía certificado.", 250, 2.5, 10, "Plaza de Armas", 20),
    ("Museos y conventos de Morelia", "cultural", "Museo Regional Michoacano, Casa Natal de Morelos y Conservatorio de las Rosas.", 320, 3.5, 9, "Jardín de las Rosas", 18),
    ("Tranvía turístico", "cultural", "Recorrido sentado por la Calzada Fray Antonio de San Miguel y el Santuario de Guadalupe.", 180, 1.5, 12, "Plaza de Armas", 30),
    ("Pátzcuaro y Janitzio", "cultural", "Pueblo Mágico, lago y artesanías purépechas. Incluye lancha.", 780, 8.0, 8, "Glorieta del Caballito", 15),
    ("Ruta de las cocineras tradicionales", "gastronomico", "Degustación de corundas, uchepos y atápakuas con cocineras purépechas.", 650, 4.0, 11, "Mercado de Dulces", 12),
    ("Mercados y antojitos", "gastronomico", "Gazpachos, carnitas y dulces típicos en tres mercados del centro.", 380, 2.5, 13, "Mercado de San Juan", 14),
    ("Cata de mezcal michoacano", "gastronomico", "Cinco mezcales con maridaje de quesos de Cotija.", 520, 2.0, 17, "Portal Hidalgo", 10),
    ("Taller de ates y dulces", "gastronomico", "Preparación de ate de membrillo y visita a fábrica artesanal.", 420, 3.0, 10, "Mercado de Dulces", 12),
    ("Santuario de la mariposa monarca", "naturaleza", "Caminata en el bosque de oyamel de Sierra Chincua (temporada nov-mar).", 950, 9.0, 7, "Glorieta del Caballito", 14),
    ("Senderismo en el cerro del Quinceo", "naturaleza", "Ascenso guiado con vista panorámica del valle de Morelia.", 350, 4.0, 7, "Estadio Morelos", 12),
    ("Los Azufres: aguas termales", "naturaleza", "Bosque, géiseres y pozas termales.", 720, 8.0, 8, "Glorieta del Caballito", 14),
    ("Avistamiento de aves en la presa de Cointzio", "naturaleza", "Recorrido tranquilo con binoculares incluidos.", 300, 3.0, 8, "Plaza Morelos", 10),
    ("Tirolesas y rappel en Los Filtros Viejos", "aventura", "Circuito de cinco tirolesas y descenso en rappel de 20 m.", 850, 5.0, 9, "Estadio Morelos", 10),
    ("Ciclismo de montaña en Jesús del Monte", "aventura", "Ruta de 18 km con bicicleta y casco incluidos.", 690, 4.5, 8, "Plaza Morelos", 8),
    ("Cañonismo en Tzararacua", "aventura", "Descenso por la cascada con equipo completo. Traslado a Uruapan.", 1350, 9.0, 7, "Glorieta del Caballito", 8),
    ("Leyendas de Morelia", "nocturno", "Recorrido teatralizado por callejones del centro.", 220, 2.0, 20, "Callejón del Romance", 25),
    ("Morelia iluminada", "nocturno", "Catedral encendida, espectáculo de luces y terrazas.", 280, 2.5, 19, "Plaza de Armas", 20),
    ("Noche de mezcalerías", "nocturno", "Tres mezcalerías del centro con guía. Solo adultos.", 480, 3.0, 20, "Portal Hidalgo", 12),
]


class Command(BaseCommand):
    help = "Carga los tours de prueba (no duplica si ya existen)"

    def handle(self, *args, **options):
        nuevos = 0
        for nombre, tipo, desc, precio, horas, salida, punto, cupo in TOURS:
            _, creado = Tour.objects.get_or_create(nombre=nombre, defaults={
                "tipo": tipo, "descripcion": desc, "precio_mxn": precio, "duracion_horas": horas,
                "hora_salida": salida, "punto_encuentro": punto, "cupo": cupo})
            nuevos += creado
        self.stdout.write(self.style.SUCCESS(f"{nuevos} tours nuevos; {Tour.objects.count()} en total"))
