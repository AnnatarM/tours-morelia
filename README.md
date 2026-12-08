# Tours Morelia — recomendador de tours y asistente del comprador

Proyectos 1 y 2 de Tópicos Selectos de Tecnologías Web y Móvil.
Dominio: **turismo local / tours**. El recomendador decide **qué tipo de tour** conviene a un grupo
(cultural, gastronómico, naturaleza, aventura o nocturno) con un árbol de decisión y reglas del negocio.
El asistente (Proyecto 2) contesta preguntas del comprador con un clasificador de intenciones entrenado,
los datos de la base y un corpus de políticas.

## Estructura

| Carpeta | Contenido |
|---|---|
| `ml/` | Generador del dataset (`generar_dataset.py`), CSV de 10 000 solicitudes y entrenamiento (`entrenar_tours.py`) |
| `ml/asistente/` | Frases del comprador (`preguntas_comprador.csv`), entrenamiento del asistente y evaluación del corpus |
| `backend/` | Django + SQLite: catálogo, recomendador (`tours/recomendador.py`), reglas (`tours/reglas.py`), reservas con folio y asistente (`tours/asistente.py`, `tours/corpus/`) |
| `app/` | App Flutter (Android, web y Windows) que consume la API |
| `docs/` | Entregas del [Proyecto 1](docs/entrega.md) y del [Proyecto 2](docs/entrega_proyecto2.md), el [análisis de patrones](docs/analisis_patrones.md) y la [declaración de uso de IA](docs/uso_de_ia.md) |
| `actividades/` | Actividad del corpus para el asistente ([RAG](actividades/rag_corpus/22121283_murillo.md)) |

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
| POST | `/tours/asistente/` | `{"mensaje": "..."}` → `intencion`, `confianza`, `respuesta` y, según el caso, `reserva`, `tours`, `fuente` o `accion` |

Ejemplo:

```powershell
curl.exe -s -X POST -H "Content-Type: application/json" -d @ml/solicitud_ejemplo.json http://127.0.0.1:8000/tours/recomendar/
```

Con `"clima": "despejado"` responde `aventura`; con `"clima": "lluvia"` el modelo sigue prefiriendo
aventura, las reglas la descartan y la respuesta llega con `"corregido": true`.

Asistente:

```powershell
curl.exe -s -X POST -H "Content-Type: application/json" -d @ml/asistente/mensaje_ejemplo.json http://127.0.0.1:8000/tours/asistente/
```

### Si el modelo no responde (respaldo)

Si falta un `.joblib` o el modelo falla al predecir, la plataforma no se cae:

- **Recomendar** responde con `"respaldo": true`: ordena los tipos por el interés del grupo y las reglas
  de la agencia deciden (confianza 0). Reservar sigue funcionando.
- **Asistente** sigue consultando folios en la base y contestando desde el corpus; lo demás responde
  `intencion: "no_disponible"`.

Para demostrarlo sin borrar archivos, se simula la caída con una variable de entorno:

```powershell
$env:TOURS_IA_CAIDA = "1"
python manage.py runserver 0.0.0.0:8000
```

Para volver a la normalidad: `Remove-Item Env:TOURS_IA_CAIDA` y reiniciar el servidor.

## App Flutter

Cuatro secciones en el menú lateral (botón ☰ arriba a la izquierda):

- **Recomendar**: formulario armado con `/tours/opciones/`; muestra el tipo sugerido, la confianza,
  si las reglas corrigieron al modelo (y por qué), el plan, el ranking completo y los tours sugeridos.
  Desde un tour sugerido se reserva y se obtiene el folio.
- **Catálogo**: búsqueda por texto y filtro por tipo, con detalle de cada tour.
- **Asistente**: chat con el asistente; muestra la intención detectada, la fuente cuando contesta desde
  el corpus, la reserva si se pregunta por un folio, tours del catálogo y un botón a Recomendar cuando se
  pide una recomendación.
- **Mi reserva**: consulta por folio.

```powershell
cd app
flutter pub get
flutter run -d chrome                                   # API en http://127.0.0.1:8000
flutter run -d emulator-5554                            # Android usa http://10.0.2.2:8000
flutter run --dart-define=API_URL=http://192.168.1.50:8000   # teléfono físico en la misma red
```

Todo el HTTP vive en `lib/api.dart`; las pantallas (`lib/pantallas/`) solo reciben objetos de `lib/modelos.dart`.

### APK para teléfono Android

La URL del backend queda fija dentro del APK, así que se compila con la IP de la PC en la red Wi-Fi
(`ipconfig` → "Adaptador de LAN inalámbrica Wi-Fi" → Dirección IPv4):

```powershell
cd app
flutter build apk --release --dart-define=API_URL=http://10.27.216.22:8000
```

El archivo queda en `app/build/app/outputs/flutter-apk/app-release.apk`. Para que el teléfono llegue al
backend, Django debe escuchar en la red (`python manage.py runserver 0.0.0.0:8000`), el teléfono debe
estar en la misma Wi-Fi y el Firewall de Windows debe permitir Python en redes privadas. Si cambia la IP
de la PC, hay que volver a compilar el APK.

## Pruebas

Backend (con el venv activado):

```powershell
cd backend
python manage.py test tours       # 24 pruebas: reglas, API, asistente y respaldo sin modelo
```

App:

```powershell
cd app
flutter test                      # pruebas de widgets (API simulada) y de letra grande
# Recorrido completo contra el backend encendido (recomendar → reservar → folio → asistente):
flutter test test/integracion_test.dart --dart-define=API_URL=http://127.0.0.1:8000
```

La prueba de integración crea una reserva real en `db.sqlite3`.

## Regenerar los modelos

Recomendador:

```powershell
cd ml
python generar_dataset.py      # solicitudes_tours.csv (semilla 42)
python entrenar_tours.py       # guarda backend/tours/modelo/modelo_tours.joblib
```

Asistente:

```powershell
cd mlsistente
python entrenar_asistente.py   # métricas y backend/tours/modelo/modelo_asistente.joblib
python evaluar_corpus.py       # qué tan bien encuentra la sección correcta del corpus
```

Si se cambia un documento de `backend/tours/corpus/` no hay que reentrenar: el índice se arma al arrancar
el servidor.

Entrenar y servir con la misma versión de scikit-learn (la de `backend/requirements.txt`).
