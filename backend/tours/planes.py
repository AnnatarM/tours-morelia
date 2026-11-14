"""Cada tipo de tour se prepara a su manera (Strategy) y una fábrica simple
convierte el nombre que da el recomendador en el objeto correcto."""

from abc import ABC, abstractmethod


class PlanDeTour(ABC):
    @abstractmethod
    def preparar(self, solicitud: dict) -> dict:
        pass

    @staticmethod
    def _guias(personas, por_guia):
        return max(1, -(-int(personas) // por_guia))


class PlanCultural(PlanDeTour):
    def preparar(self, s):
        return {"guias": self._guias(s["num_personas"], 15),
                "llevar": ["calzado cómodo", "identificación para museos"],
                "indicacion": "recorrido a pie por el centro histórico"}


class PlanGastronomico(PlanDeTour):
    def preparar(self, s):
        return {"guias": self._guias(s["num_personas"], 10),
                "llevar": ["avisar alergias o restricciones alimentarias"],
                "indicacion": "ruta de cocineras tradicionales y mercados"}


class PlanNaturaleza(PlanDeTour):
    def preparar(self, s):
        llevar = ["agua", "bloqueador", "calzado de senderismo"]
        if s["clima"] == "frio":
            llevar.append("chamarra")
        return {"guias": self._guias(s["num_personas"], 8),
                "llevar": llevar, "indicacion": "traslado en camioneta y caminata guiada"}


class PlanAventura(PlanDeTour):
    def preparar(self, s):
        return {"guias": self._guias(s["num_personas"], 5),
                "llevar": ["ropa deportiva", "cambio de ropa"],
                "indicacion": "incluye equipo de seguridad y firma de responsiva"}


class PlanNocturno(PlanDeTour):
    def preparar(self, s):
        return {"guias": self._guias(s["num_personas"], 12),
                "llevar": ["suéter"],
                "indicacion": "recorrido de leyendas con monumentos iluminados"}


PLANES = {
    "cultural": PlanCultural,
    "gastronomico": PlanGastronomico,
    "naturaleza": PlanNaturaleza,
    "aventura": PlanAventura,
    "nocturno": PlanNocturno,
}


def crear_plan(tipo: str) -> PlanDeTour:
    return PLANES[tipo]()
