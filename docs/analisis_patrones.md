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

### Respaldo si el modelo no responde (fallback) — `sugerir_con_respaldo()` en `recomendador.py`

Las vistas no llaman al árbol directamente: llaman a `sugerir_con_respaldo(solicitud)`. Si cargar el
`.joblib` o `predict_proba` lanza una excepción, se registra en el log y responde `RecomendadorReglas`,
otra implementación de la misma interfaz `RecomendadorTours`: ordena los tipos por el interés del grupo
(`ORDEN_POR_INTERES`) y las mismas reglas de `reglas.py` descartan lo imposible. La `Sugerencia` sale con
`respaldo: true` y confianza 0, y la app muestra "Recomendación de respaldo (sin modelo)".

`obtener_recomendador()` usa `lru_cache`, que no guarda las excepciones: cuando el archivo del modelo
vuelve, la siguiente petición ya usa el árbol sin reiniciar el servidor. Para demostrarlo existe
`TOURS_IA_CAIDA=1` (simula la caída, como `IA_CAIDA` en la práctica de entregas).

**Strategy en el recomendador:** `RecomendadorArbol` y `RecomendadorReglas` son dos estrategias
intercambiables detrás de la misma interfaz `RecomendadorTours.sugerir(solicitud) -> Sugerencia`; las vistas
no saben cuál respondió. Las dos terminan en `_decidir()`, que aplica las mismas reglas de `reglas.py` sobre
el orden de alternativas que cada estrategia propone (probabilidades del árbol o preferencia por interés).

**Qué evita:** que un archivo faltante o un modelo dañado tire `/recomendar/` y `/reservas/` con un error
500. Es el mismo principio que el fallback a camioneta del ejemplo de clase: un servicio que falla no debe
bloquear lo que sí se puede resolver con datos y reglas locales.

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

La interfaz se arma con piezas pequeñas que se reutilizan: `TarjetaTour` (`pantallas/catalogo.dart`) es la
tarjeta de la cuadrícula del catálogo y `FilaTour` el renglón de los tours sugeridos y del chat;
`ImagenTipo`, `ChipTipo` y `VistaError` (`formato.dart`) aparecen en varias pantallas; `BannerPortada`,
`TituloSeccion` y `barraMarca()` (`tema.dart`) dan el mismo encabezado a cada sección; `VistaReserva` (`pantallas/reserva.dart`) se usa al confirmar la reserva y al consultar por
folio. Los colores e iconos de cada tipo están en un solo mapa (`estilosTipo`).

**Qué evita:** copiar el mismo renglón o el mismo mensaje de error en cada pantalla, con diferencias que
luego hay que corregir una por una.

### Navegación y estado

- **Navegación:** `Inicio` usa un menú lateral (`NavigationDrawer`, botón ☰ de la barra superior) +
  `IndexedStack` para las cuatro secciones (Recomendar, Catálogo, Asistente, Mi reserva); conservarlas
  vivas evita perder el formulario o la conversación al cambiar de sección. Cada sección tiene su propio
  `Scaffold`, así que el botón ☰ abre el menú del `Scaffold` de `Inicio` con una `GlobalKey` (`llaveMenu`). El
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

---

# Proyecto 2 — Lo que agrega el asistente del comprador

## Backend

### Adapter — `ClasificadorJoblib` en `backend/tours/asistente.py`

`ClasificadorIntenciones` es la interfaz (`clasificar(texto) -> Intencion`). `ClasificadorJoblib` es el
adaptador: por dentro prepara el texto (`tours/texto.py`), llama a `predict_proba` del pipeline de
scikit-learn y toma la clase más probable; por fuera solo entrega `Intencion(nombre, confianza)`.

**Qué evita:** que el resto del asistente sepa de TF-IDF, de `classes_` o de arreglos de numpy. Si el
clasificador se cambiara por un modelo de lenguaje chico, se escribe otro adaptador con la misma interfaz
y los manejadores de cada intención no cambian. Es el mismo patrón que `RecomendadorArbol` del Proyecto 1.

### Un manejador por intención (despacho por tabla, parecido a Strategy) — `Asistente._manejadores`

El diccionario `_manejadores` relaciona cada intención con el método que arma la respuesta
(`_consultar_folio`, `_por_que_tipo`, `_buscar_tour`, `_pregunta_politicas`…). `responder()` clasifica,
aplica el umbral de confianza y delega.

**Qué evita:** un `if/elif` largo en la vista. Agregar una intención es una fila en el CSV, reentrenar y
un método más.

### Inyección de dependencias — `FuenteDeDatos` (asistente.py) y `DatosDelSistema` (views.py)

El asistente no importa los modelos de Django: recibe un objeto con `buscar_reserva(folio)` y
`buscar_tours(...)`. La implementación real es `DatosDelSistema` en `views.py`, que usa `Reserva.objects`
y `Tour.objects` (aquí sí hay una clase que hace de repositorio para el asistente).

**Qué evita:** que el módulo del asistente dependa de la base. Los datos vivos (folio, catálogo) siempre
vienen de SQLite en el momento de la pregunta, nunca del corpus ni del modelo.

### Recuperación sobre el corpus — `BuscadorCorpus` y `backend/tours/corpus/*.md`

El corpus se parte por sección `##` (`partir_documento`) y se indexa con TF-IDF al arrancar (no en cada
petición). Si la similitud es menor que `SIMILITUD_MINIMA`, el asistente dice que no tiene esa
información en lugar de inventarla. Cada respuesta del corpus regresa su `fuente` (documento — sección).

### Instancia única perezosa — `obtener_asistente()`

Igual que `obtener_recomendador()`: `@lru_cache(maxsize=1)` carga el `.joblib` y arma el índice del corpus
una sola vez.

### Respaldo sin clasificador — `Asistente._sin_clasificador()`

`ClasificadorJoblib` carga el modelo al primer uso. Si cargarlo o clasificar falla (o `TOURS_IA_CAIDA=1`),
`responder()` no truena: con folio en el texto consulta la reserva en la base; sin folio busca en el
corpus (`intencion: respaldo_corpus`, con su fuente) y, si el corpus no tiene la respuesta, contesta
`no_disponible` y sugiere usar las secciones de la app. Las consultas que no dependen del modelo siguen
funcionando.

### Vista delgada — `asistente` en `views.py`, ruta en `urls.py` (Front Controller)

La vista valida el JSON (que haya `mensaje`, texto, máximo 500 caracteres), llama a
`obtener_asistente().responder(mensaje, DatosDelSistema())` y responde. No entrena ni carga nada.

## Separación cliente / servidor

El `.joblib` del asistente, el corpus y el recomendador viven en el servidor. Flutter solo conoce
`POST /tours/asistente/` (y las rutas del Proyecto 1) a través de `ApiTours.asistente()` en
`app/lib/api.dart`; recibe JSON con `intencion`, `confianza`, `respuesta` y, según el caso, `reserva`,
`tours`, `fuente` o `accion`. Cambiar el modelo, reentrenarlo o corregir un documento del corpus no
requiere publicar otra versión de la app.

## Qué cambia en el cliente frente al backend

| Cliente (Flutter) | Backend (Django) |
|---|---|
| `pantallas/chat.dart`: lista de `Mensaje` (comprador, asistente o error) en el estado de la pantalla | `asistente.py`: clasificar, buscar datos, armar la respuesta |
| Estados de red: burbuja "El asistente está escribiendo…" mientras espera, burbuja de error con **Reintentar** si no hay conexión | Carga del modelo una sola vez; validación de la petición (400 si no hay mensaje) |
| Muestra lo que manda el servidor: intención y confianza, fuente, botón **Ver reserva**, tours con `FilaTour`, botón **Ir a Recomendar** | Decide qué datos incluir (`reserva`, `tours`, `fuente`, `accion`) |
| Composición: reutiliza `FilaTour` y `PantallaReserva` del Proyecto 1 | Reutiliza `Reserva.como_dict()` y `Tour.resumen()` del Proyecto 1 |
| Navegación: el chat es una de las 4 secciones del menú lateral; `irARecomendar` (callback de `Inicio`) cambia a la sección Recomendar, y `IndexedStack` conserva la conversación al cambiar de sección | — |

## Recomendador del dominio frente al asistente

| | Recomendador (Proyecto 1) | Asistente (Proyecto 2) |
|---|---|---|
| Archivo | `recomendador.py`, `reglas.py`, `modelo_tours.joblib` | `asistente.py`, `texto.py`, `corpus/`, `modelo_asistente.joblib` |
| Entrada | Datos estructurados del grupo (11 campos) | Texto libre del comprador |
| Decide | **El tipo de tour** (árbol + reglas) | **La intención** de la pregunta y qué datos buscar |
| Datos | Catálogo para los tours sugeridos | Reservas, catálogo y corpus |
| Responsabilidad | Tomar la decisión del negocio | Orientar y consultar; nunca decide el tipo de tour |

Cuando el comprador pide una recomendación, el asistente responde con `accion: abrir_recomendar` y la
app lo lleva al formulario. Cuando pregunta "¿por qué me salió X?", el asistente lee la recomendación que
el servidor guardó con la reserva (`tipo_recomendado`, `motivo`, `ranking`); no vuelve a calcularla ni la
inventa. La prueba `test_por_que_lee_la_recomendacion_guardada` lo comprueba.
