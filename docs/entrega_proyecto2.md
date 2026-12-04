# Entrega — Proyecto 2: asistente inteligente para el comprador (tours)

Mismo dominio que el Proyecto 1 (turismo local / tours en Morelia). El asistente es una sección más de
la misma app (en el menú lateral ☰): el comprador puede preguntarle al bot y seguir usando Recomendar, Catálogo y Mi reserva.

Instalación y ejecución: ver el [README](../README.md). Análisis de patrones actualizado:
[analisis_patrones.md](analisis_patrones.md) (sección *Proyecto 2*). Diseño del corpus:
[actividad RAG](../actividades/rag_corpus/22121283_murillo.md).

## Enfoque: híbrido (clasificador de intenciones + recuperación en un corpus)

De los tres caminos de los apuntes elegí el **híbrido**:

1. Un **clasificador de intenciones** entrenado por mí decide qué quiere el comprador. Es TF-IDF
   (palabras y fragmentos de caracteres, para aguantar faltas de ortografía) con regresión logística,
   guardado en `backend/tours/modelo/modelo_asistente.joblib`. Lo elegí porque corre en cualquier
   computadora del laboratorio, se entrena en segundos y da una confianza que puedo usar como umbral.
2. Según la intención, el servidor responde con **datos vivos** (reservas y catálogo en SQLite), con un
   **fragmento del corpus** (políticas, qué llevar, puntos de encuentro) o con una plantilla.

| Intención | Qué hace el servidor |
|---|---|
| `saludo`, `despedida` | Plantilla |
| `consultar_folio` | Saca el folio del texto y consulta la reserva en la base |
| `por_que_tipo` | Lee la recomendación **guardada** con la reserva (tipo, confianza, motivo, descartes) |
| `pedir_recomendacion` | No decide: manda a la pantalla Recomendar (`accion: abrir_recomendar`) |
| `buscar_tour` | Filtra el catálogo por tipo o por nombre |
| `pregunta_politicas` | Busca la sección del corpus más parecida y la devuelve con su fuente |
| `fuera_de_dominio` | Responde que eso no es de su tema |

Si la confianza del clasificador es menor que 0.30, el asistente responde `no_entendi` y pide que
reformulen, en lugar de adivinar.

## Dataset y entrenamiento

- `ml/asistente/preguntas_comprador.csv`: 234 frases escritas a mano, 8 intenciones (de 24 a 38 por
  intención), con variaciones de redacción, sin acentos, con y sin folio, y frases fuera de tema. Donde el
  cliente escribiría su folio dice `FOLIO`; el script lo reemplaza por folios al azar.
- `backend/tours/texto.py`: detecta el folio (8 caracteres hexadecimales con al menos un dígito) y lo
  cambia por una marca antes de clasificar. Lo usan igual el entrenamiento y el servidor.
- `ml/asistente/entrenar_asistente.py`: entrena fuera de la petición HTTP, imprime métricas y guarda el
  `.joblib`. Regenerar: `python entrenar_asistente.py` (desde `ml/asistente`, con el venv del backend).

### Métricas

| Prueba | Resultado |
|---|---|
| Validación cruzada (5 partes) | **80.8 %** en promedio (de 72.3 % a 87.2 %) |
| 25 % de las frases apartadas para prueba | 78.0 % |
| 12 frases nuevas escritas aparte (no están en el CSV) | 11 de 12 |

La frase nueva que falla es *"¿cuánto me cobran si cancelo un día antes?"*, que el modelo clasifica como
fuera de dominio: en el CSV casi no hay preguntas de cancelación que hablen de cobros. Es la señal de que
hay que agregar más ejemplos de esa intención, no de cambiar el modelo.

Antes de llegar a esto probé solo palabras (75 %) y solo caracteres (79 %); la combinación quedó mejor.
Con el primer CSV de 166 frases la exactitud de prueba era 64 %: el dataset flaco era el problema.

### Corpus

`backend/tours/corpus/` tiene 5 documentos para el cliente (clima y seguridad, qué llevar, reservas y
cancelaciones, puntos de encuentro, preguntas frecuentes), partidos en 34 secciones. Las reglas que
describen son las mismas de `reglas.py` y `planes.py`. `ml/asistente/evaluar_corpus.py` mide la búsqueda
con 24 preguntas y la sección que debería salir:

- Sección correcta: **22 de 24 (92 %)**. Empecé en 16 de 24; lo que más ayudó fue corregir el corpus
  (que cada sección nombre los tours a los que se refiere) y comparar palabras reducidas a su raíz.
- Preguntas que el corpus no cubre ("¿tienen estacionamiento?", "¿hay wifi en la camioneta?"): las tres
  quedan por debajo del umbral y el asistente contesta que no tiene esa información.

## Por qué el asistente no inventa la decisión del recomendador

El tipo de tour lo decide el recomendador del Proyecto 1 (árbol de decisión + reglas de la agencia), con
los datos completos del grupo. El asistente solo recibe una frase, así que no tiene con qué decidir y
tampoco le toca: si alguien pregunta "¿qué tour nos conviene?", responde que esa decisión es del
recomendador y la app ofrece el botón **Ir a Recomendar**. Cuando alguien pregunta "¿por qué me salió
gastronómico?" con su folio, el asistente no vuelve a calcular nada: lee lo que el servidor guardó al
registrar la reserva (tipo, confianza, si las reglas corrigieron y qué tipos se descartaron y por qué).
Así el bot y la pantalla de resultado siempre dicen lo mismo. Sin folio, explica en general cómo funciona
la recomendación (desde el corpus) y pide el folio.

## Si el clasificador no responde

Si falta `modelo_asistente.joblib` o falla al clasificar, el asistente no se cae: lo que no depende del
modelo sigue funcionando. Con un folio en el mensaje consulta la reserva en la base; sin folio busca en el
corpus y responde con su fuente (`intencion: respaldo_corpus`); si el corpus no tiene la respuesta,
contesta `no_disponible` y sugiere usar las secciones de la app. Se puede simular con
`TOURS_IA_CAIDA=1` (ver el [README](../README.md)); la prueba `test_asistente_sin_clasificador` lo
comprueba.

## Capturas del chat

Con el backend y la app encendidos (ver README). Para la consulta con folio, primero hagan una reserva
con el caso de lluvia del Proyecto 1 y copien el folio. Guarden las imágenes en `docs/capturas/`.

1. **Saludo** — en la sección Asistente (menú ☰), tocar la sugerencia *Hola*. Debe verse "Intención: saludo".
   → `p2-01-saludo.png`
2. **Consulta con folio** — escribir *¿dónde está mi reserva XXXXXXXX?* con su folio. Se ve la reserva
   (tour, nombre, personas, total, punto de encuentro) y el botón *Ver reserva*. → `p2-02-folio.png`
3. **Por qué me salió** (del dominio) — *¿por qué me salió ese tour? folio XXXXXXXX*. Debe decir que las
   reglas ajustaron la sugerencia porque no se opera con lluvia. → `p2-03-por-que.png`
4. **Pregunta del dominio** — *¿Qué pasa si llueve?* Responde con la política de lluvia y su fuente.
   → `p2-04-dominio.png`
5. **Pide una recomendación** — *¿Qué tour nos conviene?* Debe aparecer *Ir a Recomendar*.
   → `p2-05-recomendar.png`
6. **Fuera de dominio** — *¿Quién ganó el mundial?* → `p2-06-fuera.png`

![Saludo](capturas/p2-01-saludo.png)
![Consulta con folio](capturas/p2-02-folio.png)
![Por qué me salió](capturas/p2-03-por-que.png)
![Pregunta del dominio](capturas/p2-04-dominio.png)
![Pide una recomendación](capturas/p2-05-recomendar.png)
![Fuera de dominio](capturas/p2-06-fuera.png)
