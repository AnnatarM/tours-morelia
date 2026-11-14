import uuid

from django.db import models

TIPOS = [
    ("cultural", "Cultural"), ("gastronomico", "Gastronómico"), ("naturaleza", "Naturaleza"),
    ("aventura", "Aventura"), ("nocturno", "Nocturno"),
]


def nuevo_folio() -> str:
    return uuid.uuid4().hex[:8].upper()


class Tour(models.Model):
    nombre = models.CharField(max_length=120)
    tipo = models.CharField(max_length=20, choices=TIPOS)
    descripcion = models.TextField()
    precio_mxn = models.PositiveIntegerField(help_text="por persona")
    duracion_horas = models.DecimalField(max_digits=3, decimal_places=1)
    hora_salida = models.PositiveSmallIntegerField()
    punto_encuentro = models.CharField(max_length=120)
    cupo = models.PositiveSmallIntegerField()

    class Meta:
        ordering = ["nombre"]

    def __str__(self):
        return self.nombre

    def resumen(self) -> dict:
        return {"id": self.id, "nombre": self.nombre, "tipo": self.tipo,
                "precio_mxn": self.precio_mxn, "duracion_horas": float(self.duracion_horas),
                "hora_salida": self.hora_salida}

    def detalle(self) -> dict:
        return {**self.resumen(), "descripcion": self.descripcion,
                "punto_encuentro": self.punto_encuentro, "cupo": self.cupo}


class Reserva(models.Model):
    folio = models.CharField(max_length=12, unique=True, default=nuevo_folio, editable=False)
    cliente = models.CharField(max_length=80)
    tour = models.ForeignKey(Tour, on_delete=models.PROTECT, related_name="reservas")
    solicitud = models.JSONField()
    # Resultado del recomendador, calculado en el servidor al registrar.
    tipo_recomendado = models.CharField(max_length=20)
    confianza = models.FloatField()
    corregido = models.BooleanField()
    motivo = models.CharField(max_length=300)
    ranking = models.JSONField()
    estado = models.CharField(max_length=20, default="registrada")
    creada = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-creada"]

    def __str__(self):
        return self.folio

    def como_dict(self) -> dict:
        return {
            "folio": self.folio, "cliente": self.cliente, "estado": self.estado,
            "creada": self.creada.isoformat(timespec="seconds"),
            "tour": self.tour.resumen(),
            "total_mxn": self.tour.precio_mxn * int(self.solicitud["num_personas"]),
            "solicitud": self.solicitud,
            "recomendacion": {
                "tipo": self.tipo_recomendado, "confianza": self.confianza,
                "corregido": self.corregido, "motivo": self.motivo, "ranking": self.ranking,
            },
        }
