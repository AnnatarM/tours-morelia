# Análisis de patrones — Tours Morelia

Patrones que aparecen en mi implementación, del lado web (Django) y del lado móvil (Flutter).
Para cada uno indico dónde está y qué problema evita. Al final van los que no apliqué y por qué.

## Backend (Django, API JSON)

### Adapter — `backend/tours/recomendador.py`

`RecomendadorTours` es la interfaz: un método `sugerir(solicitud)` que devuelve una `Sugerencia`
(tipo, confianza, corregido, motivo, ranking). `RecomendadorArbol` es el adaptador: por dentro usa
`predict_proba` del árbol de scikit-learn, pandas y las reglas; por fuera solo entrega `Sugerencia`.

**Qué evita:** que las vistas y las reservas dependan de cómo responde el modelo (clases y una lista
de probabilidades). Si mañana cambio el árbol por un Random Forest o por un servicio externo, escribo
otro adaptador y cambio una línea en `obtener_recomendador()`; `views.py` no se entera.

### Strategy + fábrica simple — `backend/tours/planes.py`

Cada tipo de tour se prepara distinto: cuántos guías por persona (15 en cultural, 5 en aventura),
qué llevar y qué indicación darle al grupo. `PlanDeTour` define `preparar(solicitud)` y hay una clase
por tipo (`PlanCultural`, `PlanAventura`, …). La función `crear_plan(tipo)` usa el diccionario `PLANES`
para convertir el nombre que da el recomendador en el objeto correcto.

**Qué evita:** un `if tipo == "aventura": … elif tipo == "naturaleza": …` dentro de la vista, que crece
con cada tipo nuevo. Agregar un tipo es una clase más y una entrada en `PLANES`.

### Reglas del negocio separadas del modelo — `backend/tours/reglas.py`

`motivo_de_rechazo(tipo, solicitud)` dice por qué un tipo no se puede ofrecer (aventura con lluvia,
nocturno antes de las 18:00, naturaleza con movilidad reducida…). El recomendador recorre el ranking
del modelo y se queda con el primer tipo que las reglas permiten. No le pongo nombre GoF (se parece a
una Strategy de validación), pero la decisión de diseño es clara: el modelo propone, las reglas
deciden. El mismo archivo lo usa `ml/generar_dataset.py`, así que el dataset y el servidor aplican
exactamente las mismas reglas.

**Qué evita:** reentrenar el modelo para cambiar una política de la agencia, y que una sugerencia
imposible llegue al cliente porque el árbol se equivocó.

### Instancia única perezosa (estilo Singleton) — `obtener_recomendador()` en `recomendador.py`

`@lru_cache(maxsize=1)` hace que el `.joblib` se cargue la primera vez que se pide y después se
reutilice el mismo objeto. No es un Singleton clásico (nada impide crear otro `RecomendadorArbol`
aparte, por ejemplo con otro archivo de modelo), pero cumple la intención.

**Qué evita:** leer el archivo del modelo del disco en cada petición. Es seguro compartirlo porque nadie
lo modifica mientras el servidor corre; los datos que sí cambian (reservas) viven en la base de datos.

### Front Controller — `backend/config/urls.py` y `backend/tours/urls.py`

Todas las peticiones entran por Django, que las pasa por el middleware y después resuelve la ruta:
`config/urls.py` manda todo lo que empieza con `tours/` a `tours/urls.py`, y ahí cada ruta apunta a una
vista (`catalogo`, `recomendar`, `registrar_reserva`, `reserva_por_folio`…).

**Qué evita:** un archivo de entrada con un `if/else` gigante por URL. Agregar un endpoint es una línea
en `urls.py` y una función en `views.py`.

### Middleware (cadena de procesamiento) — `backend/tours/cors.py`

`CorsDesarrollo` envuelve a `get_response`: deja pasar la petición al siguiente eslabón y a la respuesta
le agrega los encabezados de CORS; a las peticiones `OPTIONS` les responde sin llegar a la vista. Es la
cadena de middleware de Django (parecido a Chain of Responsibility / Decorator).

**Qué evita:** repetir los encabezados en cada vista para que Flutter web (otro puerto) pueda llamar a la API.

### Repository (parcial) — `Tour.objects` / `Reserva.objects` en `views.py`

El acceso a datos pasa por el ORM de Django: los *managers* (`Tour.objects.filter(...)`) hacen el papel
de repositorio y yo no escribo SQL. **Lo aplico solo a medias:** no hay una clase repositorio propia; las
vistas arman las consultas directamente (por ejemplo, la búsqueda con `Q(...)` en `catalogo` y los tours
que caben en presupuesto en `_tours_sugeridos`). Con dos modelos y consultas cortas me pareció
suficiente; si las consultas crecieran, las movería a un `TourRepository` o a un *manager* propio.

**Qué evita (lo que sí hace el ORM):** SQL repetido y atado a SQLite; cambiar a PostgreSQL no toca el código.

### MVC (a grandes rasgos, MTV en Django)

- **Modelo:** `models.py` (`Tour`, `Reserva`). Cada modelo sabe convertirse a diccionario
  (`resumen()`, `detalle()`, `como_dict()`), así el formato del JSON no se repite en las vistas.
- **Controlador:** `views.py`. Las vistas son delgadas: leen el JSON, validan (`validar_solicitud`),
  delegan al recomendador y a los planes, y responden.
- **Vista:** no hay plantillas HTML; la "vista" es el JSON y quien la pinta es la app Flutter.

**Qué evita:** mezclar validación, consultas y formato de respuesta en un mismo lugar.

## Cliente (Flutter)

### Capa de acceso a la API (Gateway / Repository del cliente) — `app/lib/api.dart`

`ApiTours` es el único archivo que conoce URLs, `http`, JSON y códigos de estado. Las pantallas piden
objetos (`catalogo()`, `recomendar()`, `reservar()`, `reserva(folio)`) y reciben `Tour`, `Recomendacion`,
`Reserva`. Los errores se convierten en `ErrorApi` con un mensaje que se puede mostrar tal cual. La URL
base se configura con `--dart-define=API_URL=...` (y en el emulador de Android usa `10.0.2.2`).

**Qué evita:** URLs y `jsonDecode` regados por todas las pantallas; cambiar una ruta del backend se
corrige en un solo lugar.

### Modelos del cliente (DTO) — `app/lib/modelos.dart`

Cada clase (`Tour`, `Recomendacion`, `FilaRanking`, `Plan`, `Reserva`) tiene un `desdeJson`. Las pantallas
usan campos con tipo (`r.confianza`, `r.corregido`) en lugar de `mapa['confianza']`.

**Qué evita:** errores por llaves mal escritas y conversiones de tipo repetidas en la interfaz.

### Inyección de dependencias con `InheritedWidget` — `ProveedorApi` en `app/lib/main.dart`

`ProveedorApi` pone una sola instancia de `ApiTours` en lo alto del árbol de widgets y cada pantalla la
obtiene con `ProveedorApi.de(context)`.

**Qué evita:** pasar la API por constructor pantalla tras pantalla y crear clientes HTTP nuevos en cada
una. Además permite probar: en `test/widget_test.dart` le inyecto una API con un `MockClient` y las
pantallas no saben que no hay servidor.

### Composición de widgets

La interfaz se arma con piezas pequeñas que se reutilizan: `FilaTour` (`pantallas/catalogo.dart`) se usa
en el catálogo y en los tours sugeridos; `ChipTipo` y `VistaError` (`formato.dart`) aparecen en varias
pantallas; `VistaReserva` (`pantallas/reserva.dart`) se usa al confirmar la reserva y al consultar por
folio. Los colores e iconos de cada tipo están en un solo mapa (`estilosTipo`).

**Qué evita:** copiar el mismo renglón o el mismo mensaje de error en cada pantalla, con diferencias que
luego hay que corregir una por una.

### Navegación y estado

- **Navegación:** `Inicio` usa `NavigationBar` + `IndexedStack` para las tres secciones (Recomendar,
  Catálogo, Mi reserva); conservar las tres vivas evita perder el formulario al cambiar de pestaña. El
  flujo de recomendación usa la pila de `Navigator` (resultado → detalle → reserva) y, al confirmar,
  `pushAndRemoveUntil` regresa al inicio para que "atrás" no vuelva a la reserva ya hecha.
- **Estado:** `StatefulWidget` + `FutureBuilder`. Cada pantalla guarda el `Future` de su petición y el
  `FutureBuilder` decide qué mostrar: cargando, error con botón de reintentar, o datos. No usé Provider,
  Bloc ni Riverpod: el estado de cada pantalla es local y no se comparte, así que no lo necesitaba.

**Qué evita:** pantallas en blanco o que truenan cuando el servidor no responde; los tres estados se
manejan siempre igual.

## Patrones que no apliqué

- **Observer:** no hay datos que cambien por su cuenta y que varias pantallas deban escuchar; cada
  pantalla pide lo suyo cuando se abre.
- **State:** la reserva tiene un campo `estado`, pero en este proyecto siempre es `registrada`. Si
  después se confirma, se paga o se cancela con reglas distintas en cada fase, ahí sí convendría.
- **Facade:** `ApiTours` se parece a una fachada, pero solo envuelve un servicio (la API); lo describo
  mejor como capa de acceso a datos.
