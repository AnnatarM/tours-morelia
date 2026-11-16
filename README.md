# Tours Morelia — recomendador de tours

Proyecto 1 de Tópicos Selectos de Tecnologías Web y Móvil.
Dominio: **turismo local / tours**. El recomendador decide **qué tipo de tour** conviene a un grupo
(cultural, gastronómico, naturaleza, aventura o nocturno) con un árbol de decisión y reglas del negocio.

## Estructura

| Carpeta | Contenido |
|---|---|
| `ml/` | Generador del dataset (`generar_dataset.py`), CSV de 10 000 solicitudes y entrenamiento (`entrenar_tours.py`) |
| `backend/` | Django + SQLite: catálogo, recomendador (`tours/recomendador.py`), reglas (`tours/reglas.py`) y reservas con folio |
| `app/` | App Flutter (Android, web y Windows) que consume la API |
| `docs/` | [Entrega](docs/entrega.md) (métricas, caso de corrección, comparación con el ejemplo de clase, capturas) y [análisis de patrones](docs/analisis_patrones.md) |

## Backend

Un comando por línea (Windows PowerShell 5.1 no acepta `&&`):

```powershell
cd backend
python -m venv .venv
.venv\Scripts\activate            # Linux/macOS: source .venv/bin/activate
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

```powershell
curl.exe -s -X POST -H "Content-Type: application/json" -d @ml/solicitud_ejemplo.json http://127.0.0.1:8000/tours/recomendar/
```

Con `"clima": "despejado"` responde `aventura`; con `"clima": "lluvia"` el modelo sigue prefiriendo
aventura, las reglas la descartan y la respuesta llega con `"corregido": true`.

## App Flutter

Tres secciones en la barra inferior:

- **Recomendar**: formulario armado con `/tours/opciones/`; muestra el tipo sugerido, la confianza,
  si las reglas corrigieron al modelo (y por qué), el plan, el ranking completo y los tours sugeridos.
  Desde un tour sugerido se reserva y se obtiene el folio.
- **Catálogo**: búsqueda por texto y filtro por tipo, con detalle de cada tour.
- **Mi reserva**: consulta por folio.

```powershell
cd app
flutter pub get
flutter run -d chrome                                   # API en http://127.0.0.1:8000
flutter run -d emulator-5554                            # Android usa http://10.0.2.2:8000
flutter run --dart-define=API_URL=http://192.168.1.50:8000   # teléfono físico en la misma red
```

Todo el HTTP vive en `lib/api.dart`; las pantallas (`lib/pantallas/`) solo reciben objetos de `lib/modelos.dart`.

## Pruebas

Backend (con el venv activado):

```powershell
cd backend
python manage.py test tours       # 11 pruebas de reglas y API
```

App:

```powershell
cd app
flutter test                      # pruebas de widgets con la API simulada
# Recorrido completo contra el backend encendido (recomendar → reservar → consultar folio):
flutter test test/integracion_test.dart --dart-define=API_URL=http://127.0.0.1:8000
```

La prueba de integración crea una reserva real en `db.sqlite3`.

## Regenerar el modelo

```powershell
cd ml
python generar_dataset.py      # solicitudes_tours.csv (semilla 42)
python entrenar_tours.py       # guarda backend/tours/modelo/modelo_tours.joblib
```

Entrenar y servir con la misma versión de scikit-learn (la de `backend/requirements.txt`).
