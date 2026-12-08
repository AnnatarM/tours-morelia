# Declaración de uso de inteligencia artificial

**Alumno:** Annatar Armando Murillo Rivera · **Matrícula:** 22121283
**Proyecto:** Tours Morelia (Proyectos 1 y 2 de Tópicos Selectos de Tecnologías Web y Móvil)
**Herramienta:** Claude (Anthropic), usado como asistente de programación (Claude Code).

## Qué hice yo

Todo el **diseño y el planteamiento** de la aplicación son míos:

- Elegí cómo adaptar el recomendador a mi dominio (turismo local / tours): que decida el **tipo de tour**
  (cultural, gastronómico, naturaleza, aventura o nocturno) a partir de los datos del grupo.
- Definí los campos de entrada (personas, edades, presupuesto, horas, hora de inicio, movilidad reducida,
  nivel de actividad, interés, clima y tipo de grupo), las **reglas de la agencia** (por ejemplo, no hay
  aventura con lluvia ni nocturno antes de las 18:00) y el plan de cada tipo de tour.
- Planteé el flujo de la app: formulario → recomendación → tours sugeridos → reserva con folio → consulta
  por folio, y para el Proyecto 2 un asistente híbrido (clasificador de intenciones + corpus) que **no**
  decide el tipo de tour, sino que remite al recomendador.
- Decidí la arquitectura (Django + SQLite como API JSON y Flutter como cliente), los endpoints, las
  pantallas, las intenciones del asistente y el contenido del corpus.
- Elegí la dirección visual de la interfaz (tomé como referencia sitios de reserva de tours), el menú
  lateral y la fuente.

## Qué hizo la IA

- **Escribir el código** a partir de mis indicaciones: backend en Django, scripts de datos y entrenamiento,
  y la app en Flutter.
- **Sugerirme correcciones** cuando algo estaba hecho de forma poco eficiente o poco clara, por ejemplo:
  cargar el modelo una sola vez en lugar de en cada petición, separar las reglas del modelo, concentrar
  todo el HTTP de la app en un solo archivo, y agregar un respaldo para que la plataforma siga funcionando
  si el modelo no responde.
- **Apoyarme a hacer una interfaz más bonita y usable**: colores con buen contraste, formulario por pasos,
  tarjetas de tour, indicadores de carga y soporte de letra grande.
- Apoyarme a redactar y mantener al día la documentación (README, entregas y análisis de patrones).

## Datos y entrenamiento propios

Los datos y los dos modelos son propios del proyecto: no usé modelos ya entrenados ni datasets descargados
de internet, y ningún servicio de IA externo interviene cuando la app está funcionando.

- **Recomendador:** el dataset de 10 000 solicitudes (`ml/solicitudes_tours.csv`) lo genera el script
  `ml/generar_dataset.py` (semilla 42) con las reglas de la agencia de `backend/tours/reglas.py`. El árbol de
  decisión se entrena con `ml/entrenar_tours.py` y se guarda en `backend/tours/modelo/modelo_tours.joblib`.
- **Asistente:** las 234 frases del comprador (`ml/asistente/preguntas_comprador.csv`, 8 intenciones) y los
  5 documentos del corpus (`backend/tours/corpus/`) son del dominio de tours en Morelia. El clasificador se
  entrena con `ml/asistente/entrenar_asistente.py` y se guarda en `backend/tours/modelo/modelo_asistente.joblib`.
- Los dos modelos se entrenan con scikit-learn en la propia computadora, fuera de las peticiones HTTP, y
  las métricas se reportan en las entregas.

## Qué revisé y verifiqué yo

- Revisé que la app hiciera lo que yo había diseñado: probé el flujo completo en el navegador y en mi
  teléfono Android (recomendar con el caso de lluvia, reservar, consultar el folio y conversar con el
  asistente).
- Corrí las pruebas del backend y de Flutter y revisé las capturas de la entrega.
- Pedí cambios cuando algo no se veía o no funcionaba como quería (por ejemplo, el filtro seleccionado
  del catálogo que no mostraba su nombre).
- Revisé que el análisis de patrones coincidiera con el código entregado.

## Lo que puedo explicar sin la IA

Puedo explicar el recorrido completo de una petición: formulario en Flutter → `api.dart` → ruta de Django →
validación → modelo (`.joblib`) → reglas → JSON → pantalla, y en el asistente: pregunta → clasificador →
datos de la base o corpus → respuesta.
