# Entrega — Proyecto 1: datos y recomendador (Turismo local / tours)

Dominio asignado: **turismo local / tours**. El recomendador decide **qué tipo de tour** le conviene a un
grupo (cultural, gastronómico, naturaleza, aventura o nocturno) y, con ese tipo, la app sugiere tours
concretos del catálogo con su horario de salida.

Instalación y ejecución: ver el [README](../README.md). Análisis de patrones: [analisis_patrones.md](analisis_patrones.md).

## Qué recomienda mi sistema frente al ejemplo de clase

En la plataforma de entregas de clase, el árbol recibe las características de un paquete (distancia,
peso, medidas, si es frágil o refrigerado, clima, hora, tráfico) y recomienda un **medio de transporte**:
bicicleta, moto, camioneta o dron. En mi proyecto lo que se describe es un **grupo de personas** que
quiere un tour en Morelia: cuántos son, el rango de edades, el presupuesto por persona, las horas
disponibles, la hora a la que quieren salir, si alguien tiene movilidad reducida, su nivel de actividad,
su interés principal, el clima esperado y el tipo de grupo. Con eso el modelo recomienda un **tipo de
tour**. Reutilicé la tubería de clase (dataset → árbol → `.joblib` → adaptador → reglas → endpoint), pero
cambié los datos, las etiquetas y las reglas: aquí las reglas no hablan de peso o distancia sino de
seguridad y operación (no hay aventura con lluvia ni con menores de 12, los tours nocturnos salen a partir
de las 18:00, los museos cierran a las 18:00). Además, la recomendación no termina en el tipo: arma un
plan del recorrido (guías necesarios y qué llevar) y lista los tours del catálogo que caben en el
presupuesto y en el tiempo del grupo, para que el usuario reserve uno y reciba su folio.

## Datos y modelo

- `ml/generar_dataset.py` genera 10 000 solicitudes sintéticas (semilla 42). La etiqueta sale de una
  puntuación por tipo (con una pequeña variación al azar en cada puntuación, porque dos asesores no
  siempre deciden igual); se descartan los tipos que prohíben las reglas (`backend/tours/reglas.py`, el
  mismo archivo que usa el servidor) y se elige el permitido con más puntos. Con probabilidad de 6 % la
  etiqueta es el **segundo** tipo permitido con más puntos (ruido), para que no sea una tabla de reglas
  perfecta.
- `ml/entrenar_tours.py` entrena un árbol de decisión (profundidad 8) con 8 000 filas y lo evalúa con 2 000.

Resultados con los datos de prueba:

| Tipo | Precisión | Recall | Casos |
|---|---|---|---|
| aventura | 0.454 | 0.750 | 72 |
| cultural | 0.824 | 0.844 | 802 |
| gastronómico | 0.860 | 0.801 | 577 |
| naturaleza | 0.785 | 0.753 | 296 |
| nocturno | 0.920 | 0.866 | 253 |
| **Exactitud total** | | **81.8 %** | 2 000 |

Aventura es la clase más difícil: es la menos frecuente (72 de 2 000) y el árbol la confunde con
cultural. Si se le pide al modelo una sugerencia para cada una de las 10 000 solicitudes, en **315 casos
(3.1 %)** propone un tipo que las reglas no permiten; esos casos los corrigen las reglas en el servidor.

## Caso en que las reglas corrigen al modelo

Solicitud (es `ml/solicitud_ejemplo.json` con el clima cambiado a lluvia): 4 amigos de 22 a 30 años,
$900 por persona, 5 horas disponibles, salida a las 9:00, sin movilidad reducida, nivel de actividad
alto, interés en adrenalina, **clima: lluvia**.

Respuesta de `POST /tours/recomendar/`:

| Tipo | Probabilidad del modelo | ¿Posible? | Motivo de descarte |
|---|---|---|---|
| aventura | 52.0 % | No | no se opera con lluvia |
| **gastronómico** | **27.5 %** | **Sí** | — |
| cultural | 15.9 % | Sí | — |
| naturaleza | 4.6 % | No | no se opera con lluvia |
| nocturno | 0.0 % | No | solo sale a partir de las 18:00 |

Resultado: `tipo: gastronomico`, `confianza: 0.275`, `corregido: true`, `preferido_modelo: aventura`, con
el motivo *"el modelo prefería aventura, pero las reglas lo descartaron: no se opera con lluvia"*.

**Por qué pasa.** El modelo da exactamente las mismas probabilidades con lluvia que con cielo despejado
(con despejado la respuesta es aventura, 52 %, sin corrección). Lo comprobé recorriendo el árbol: las dos
solicitudes caen en la misma hoja, y el camino hasta ella pregunta por el interés, la hora de inicio, la
edad mínima y el presupuesto, pero nunca por el clima. Como la aventura es poco frecuente en los datos,
el árbol no llegó a separar "aventura con sol" de "aventura con lluvia" en esa rama. La regla
`motivo_de_rechazo` sí lo sabe: recorre el ranking del modelo, descarta aventura y naturaleza por la
lluvia y nocturno por la hora, y se queda con la siguiente opción posible, gastronómico. Ese es
justamente el punto de separar las reglas del modelo: una restricción de seguridad no puede depender de
que el árbol la haya aprendido.

La reserva que se hace después guarda este mismo resultado, **recalculado en el servidor**: `views.py`
no confía en lo que mande la app, vuelve a ejecutar modelo + reglas y guarda `tipo_recomendado`,
`confianza`, `corregido`, `motivo` y el `ranking` junto con el folio.

## Si el modelo no responde

Las vistas piden la recomendación a `sugerir_con_respaldo()`. Si el `.joblib` falta o el árbol falla al
predecir, responde `RecomendadorReglas`: ordena los tipos según el interés del grupo y las mismas reglas
deciden. Con el caso de lluvia de arriba (interés adrenalina) el orden es aventura, naturaleza, nocturno,
cultural…; las reglas descartan los tres primeros y el resultado es **cultural**, con `respaldo: true` y
confianza 0. La app lo avisa ("Recomendación de respaldo (sin modelo)") y la reserva se registra igual.
Cuando el archivo del modelo vuelve, la siguiente petición usa el árbol otra vez sin reiniciar.

Se puede simular con `TOURS_IA_CAIDA=1` (ver el [README](../README.md)); lo comprueban las pruebas de
`RespaldoTest` en `backend/tours/tests.py`.

## Capturas: entradas → recomendación → reglas → registro → folio

Con el backend y la app encendidos (ver README), usar el caso de lluvia de arriba. Guardar las imágenes
en `docs/capturas/` con estos nombres para que aparezcan aquí abajo.

1. **Entradas** — sección Recomendar (menú ☰) con el formulario lleno: Personas 4, Edad mínima 22, Edad máxima 30,
   Presupuesto 900, Horas 5, Hora de inicio 9, Nivel de actividad Alto, Interés Adrenalina, Clima Lluvia,
   Tipo de grupo Amigos. → `01-entradas.png`
2. **Recomendación** — parte de arriba del resultado: "Tour gastronómico", confianza 28 % y el aviso
   "Ajustado por las reglas de la agencia". → `02-recomendacion.png`
3. **Reglas** — sección "Cómo decidió el modelo": aventura 52 % descartada por lluvia, gastronómico
   elegido. → `03-reglas.png`
4. **Registro** — detalle de un tour sugerido y el diálogo "Confirmar reserva" con el nombre escrito.
   → `04-registro.png`
5. **Folio** — pantalla "Reserva registrada" con el folio. → `05-folio.png`
6. **Consulta por folio** (adicional) — sección Mi reserva (menú ☰) buscando ese folio. → `06-consulta.png`

![Entradas](capturas/01-entradas.png)
![Recomendación](capturas/02-recomendacion.png)
![Reglas](capturas/03-reglas.png)
![Registro](capturas/04-registro.png)
![Folio](capturas/05-folio.png)
![Consulta por folio](capturas/06-consulta.png)
