# Tours Morelia — recomendador de tours

Proyecto 1 de Tópicos Selectos de Tecnologías Web y Móvil.
Dominio: **turismo local / tours**. El recomendador decide **qué tipo de tour** conviene a un grupo
(cultural, gastronómico, naturaleza, aventura o nocturno) con un árbol de decisión y reglas del negocio.

## Estructura

| Carpeta | Contenido |
|---|---|
| `ml/` | Generador del dataset (`generar_dataset.py`), CSV de 10 000 solicitudes y entrenamiento (`entrenar_tours.py`) |
| `backend/` | Django + SQLite: catálogo, recomendador (`tours/recomendador.py`), reglas (`tours/reglas.py`) y reservas con folio |

## Backend

```bash
cd backend
python -m venv .venv && source .venv/bin/activate      # Windows: .venv\Scripts\activate
pip install -r requirements.txt
python manage.py migrate
python manage.py sembrar        # carga los 18 tours de prueba
python manage.py runserver 0.0.0.0:8000
```

| Método | Ruta | Qué hace |
|---|---|---|
| GET | `/tours/catalogo/?q=texto&tipo=cultural` | Listado y búsqueda |
| GET | `/tours/catalogo/<id>/` | Detalle de un tour |
| GET | `/tours/opciones/` | Valores permitidos para el formulario |
| POST | `/tours/recomendar/` | Modelo + reglas: tipo, confianza, `corregido`, ranking, plan y tours sugeridos |
| POST | `/tours/reservas/` | Registra la reserva con el resultado del servidor y devuelve el folio |
| GET | `/tours/reservas/<folio>/` | Consulta por folio |

Ejemplo:

```bash
curl -s -X POST -H "Content-Type: application/json" -d @ml/solicitud_ejemplo.json http://127.0.0.1:8000/tours/recomendar/
```

Con `"clima": "despejado"` responde `aventura`; con `"clima": "lluvia"` el modelo sigue prefiriendo
aventura, las reglas la descartan y la respuesta llega con `"corregido": true`.

## Regenerar el modelo

```bash
cd ml
python generar_dataset.py      # solicitudes_tours.csv (semilla 42)
python entrenar_tours.py       # guarda backend/tours/modelo/modelo_tours.joblib
```

Entrenar y servir con la misma versión de scikit-learn (la de `backend/requirements.txt`).
