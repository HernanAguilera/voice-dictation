# TK01 · Dictado local de extremo a extremo, fase 1

## Estado y estimación

1. Estado: cerrada (paso 7 de `flujo-tareas`), con las verificaciones del plan V1–V10 en PASS. Evidencia de cierre: V1, V4, V5, V7, V8, V9 y V10 mediante los ensayos aislados de `tests/TK01-logic.sh`; V2, V3 y V6 con una ejecución real de extremo a extremo aportada por el usuario: captura cerrada en un WAV PCM mono de 16 bits a 16 kHz esperando al grabador antes de transcribir, transcripción local no vacía mediante una única invocación de `whisper-cli` con texto recibido en la ventana destino, y `dictate check` con los comandos necesarios, el modelo, la configuración y el micrófono disponibles. Sin defectos pendientes.
2. Estimación: **8 puntos, especulativa**. No hay tareas completadas que sirvan de ancla histórica en el repositorio.
3. Esfuerzo considerado: un único script de shell que coordina grabación, transcripción, escritura, configuración y diagnóstico entre invocaciones separadas. Incluye las salidas de error del diseño, la alternancia entre inicio y finalización y el inicio repetido sin efecto sobre una grabación en curso, sin servicio residente ni componentes nuevos. La alternancia y el inicio repetido reutilizan el estado de grabación ya necesario; se conserva la estimación inicial de 8 puntos y se reestimará al ajustar el plan.
4. Dependencias de otras tareas: ninguna.

## Objetivo

Permitir que una persona dicte y reciba el texto en la ventana activa, con envío automático opcional. El modo del atajo se elige en `~/.config/sway/config`: mantener pulsado inicia al pulsar y finaliza al soltar mediante `start`/`stop`; dos pulsaciones inician y finalizan mediante `toggle`. Todo el reconocimiento ocurre localmente mediante un `whisper-cli` por dictado.

## Fuentes y alcance

1. Encargo del usuario: implementar únicamente la fase 1 de `docs/architecture.md`, con el mínimo de tareas para disponer del software funcionando.
2. `docs/architecture.md:16-67`: flujo, componentes, rutas y comportamiento ante errores.
3. `docs/decisions.md:19-35` y `docs/configuration.md:5-62`: script de shell, configuración y ejemplos de ambos modos de atajo. La decisión expresa del usuario de recuperar ambos modos sustituye la exclusión anterior.
4. `docs/usage.md:24-29`: comandos `start`, `stop`, `toggle` y `check`, y registro.
5. `docs/installation.md:46-72`: enlace del ejecutable, atajo y diagnóstico; no se pide un instalador.
6. Entregable: ejecutable `dictate` en la raíz del repositorio, utilizable con la instalación y el atajo ya documentados.

## Requisitos y criterios de aceptación

### R1 · Configuración local — funcional

1. Actor: `dictate`. Disparador: invocación de un comando.
2. Precondición: ninguna configuración personal es necesaria para usar los valores por defecto.
3. Resultado observable: carga las variables definidas en `~/.config/voice-dictation/config` y conserva los valores por defecto para las omitidas: `LANGUAGE=es`, modelo `~/.cache/voice-dictation/models/ggml-large-v3-turbo-q5_0.bin`, `THREADS` igual al número de núcleos físicos, `SUBMIT=false`, `TYPE_DELAY_MS=10`, `MIN_DURATION_MS=300` y `NOTIFY=true`.
4. Fuente: `docs/configuration.md:5-30`. El `THREADS=8` del ejemplo no sustituye el valor por defecto de la tabla.

### R2 · Inicio de grabación — funcional

1. Actor: persona usuaria, mediante sway o invocación directa. Disparador: `dictate start`.
2. Precondición: no hay grabación en curso y están disponibles el micrófono y la herramienta de grabación.
3. Resultado observable: comienza la captura local en segundo plano, queda identificado el proceso para detenerlo desde otra invocación y el audio se guarda como WAV mono de 16 kHz en `$XDG_RUNTIME_DIR/voice-dictation/take.wav`.
4. Fuente: `docs/architecture.md:18-26,35-38,49-57`.

### R3 · Finalización y transcripción — funcional

1. Actor: persona usuaria. Disparador: `dictate stop`.
2. Precondición: hay una grabación en curso y están disponibles el modelo y el transcriptor.
3. Resultado observable: detiene la grabación, espera al cierre del archivo y transcribe localmente con una invocación de `whisper-cli`, utilizando `MODEL`, `LANGUAGE` y `THREADS`. `LANGUAGE=auto` permite detección del idioma.
4. Fuente: `docs/architecture.md:25-29,44-47` y `docs/configuration.md:24-26`.

### R4 · Escritura y envío — funcional

1. Actor: `dictate`. Disparador: transcripción no vacía de una grabación que alcanza `MIN_DURATION_MS`.
2. Precondición: la ventana destinataria tiene el foco al terminar la transcripción y la escritura está disponible.
3. Resultado observable: el texto se teclea en esa ventana con acentos y ñ, respetando `TYPE_DELAY_MS`, sin modificar el portapapeles. Con `SUBMIT=false` no se envía Intro; con `SUBMIT=true` se envía Intro después de escribir.
4. Fuente: `docs/architecture.md:29-31,40` y `docs/configuration.md:27-28`.

### R5 · Descartes y parada sin grabación — regla de negocio

1. Actor: `dictate`. Disparador: `dictate stop`.
2. Precondición: ninguna.
3. Resultado observable: sin grabación en curso no realiza ninguna acción; una grabación menor que `MIN_DURATION_MS` se descarta sin transcribir ni escribir; una transcripción vacía no produce escritura. En ninguno de estos casos se envía Intro.
4. Fuente: `docs/architecture.md:27,63-67` y `docs/configuration.md:29`.

### R6 · Diagnóstico de disponibilidad — funcional

1. Actor: persona usuaria. Disparador: `dictate check`.
2. Precondición: ninguna.
3. Resultado observable: informa de la disponibilidad de los comandos necesarios, el modelo, el micrófono y la configuración; identifica lo que falta. Distingue `wl-copy` y `notify-send` como opcionales, cuya ausencia no impide dictar.
4. Fuente: `docs/architecture.md:66`, `docs/usage.md:27` y `docs/installation.md:66-72`.

### R7 · Errores y recuperación del texto — funcional

1. Actor: `dictate`. Disparador: falta un comando necesario, el modelo o el micrófono durante `dictate stop`, o falla la escritura.
2. Precondición: se solicita finalizar un dictado; para recuperar texto, existe transcripción no vacía.
3. Resultado observable: registra la falta o el fallo en `~/.local/state/voice-dictation/dictate.log`. Si falla `wtype` y está disponible `wl-copy`, deja el texto transcrito en el portapapeles como respaldo.
4. Fuente: `docs/architecture.md:57,65-66`.

### R8 · Avisos opcionales — funcional

1. Actor: `dictate`. Disparador: comienza la grabación o la transcripción.
2. Precondición: ninguna.
3. Resultado observable: con `NOTIFY=true` y `notify-send` disponible muestra «Grabando» o «Transcribiendo», respectivamente. Con `NOTIFY=false` no muestra esos avisos; la ausencia de `notify-send` no impide el dictado.
4. Fuente: `docs/architecture.md:42`, `docs/configuration.md:30` y `docs/installation.md:72`.

### R9 · Alternancia según el estado de grabación — funcional

1. Actor: persona usuaria, mediante sway o invocación directa. Disparador: `dictate toggle`.
2. Precondición: las dependencias del inicio o de la finalización están disponibles, según el estado de grabación.
3. Resultado observable: si no hay grabación en curso, inicia con el comportamiento de `dictate start`; si la hay, la finaliza con el comportamiento de `dictate stop`, incluidos transcripción, escritura, envío opcional y descartes definidos en R2–R8. Tras finalizar, no queda una grabación en curso.
4. Fuente: decisión expresa del usuario y `docs/configuration.md:41-62`, junto con `docs/usage.md:26`. La elección entre mantener pulsado y dos pulsaciones se realiza mediante los dos ejemplos de sway; no requiere una variable ni opción nueva del script.

### R10 · Inicio repetido sin efecto — funcional

1. Actor: persona usuaria, mediante el atajo de mantener pulsado de sway o invocación directa. Disparador: una nueva invocación de `dictate start`.
2. Precondición: hay una grabación en curso.
3. Resultado observable: no realiza ninguna acción; no inicia otra captura, no detiene ni reinicia la existente y no altera el audio, el identificador del proceso ni la marca de inicio de la toma en curso. La misma toma continúa hasta su finalización mediante `stop` o `toggle`.
4. Fuente: decisión expresa del usuario y extracto aportado de `man 5 sway`: «Unless the flag --no-repeat is set, the command will be run repeatedly when the key is held». El atajo existente de `docs/configuration.md:45-52` puede repetir `start` mientras se mantiene pulsado.

## Restricciones

1. Reconocimiento local, sin enviar audio a servicios externos; un `whisper-cli` por dictado. Fuente: encargo y `docs/architecture.md:9-14,44-47`.
2. Script de shell y componentes del diseño aprobado; sin servicios residentes ni nuevas capas. Fuente: `docs/decisions.md:21-28`.
3. Fase 2, otros escritorios, corrección mediante modelos de lenguaje, indicador en pantalla e historial quedan fuera. Fuente: `docs/architecture.md:9-14,44-47`.
4. La instalación personal y la asignación del atajo siguen los pasos existentes; no se modifican automáticamente archivos personales. Fuente: `docs/installation.md:46-64`.
5. Los dos modos del atajo se eligen exclusivamente en la configuración de sway con los ejemplos de `docs/configuration.md:41-62`; esta tarea no cambia esa configuración personal ni añade una variable u opción de modo al script. Fuente: decisión expresa del usuario.

## Puntos abiertos y riesgos no bloqueantes

1. No quedan decisiones pendientes que impidan redactar esta tarea. Ambos modos del atajo están incluidos por decisión expresa del usuario; F7 sigue siendo un ejemplo sustituible, con español por defecto y avisos opcionales activados por defecto.
2. Pulsaciones durante una transcripción y recuperación de procesos interrumpidos no tienen comportamiento definido en el diseño. Se registran como casos borde no bloqueantes, sin añadir requisitos. El inicio repetido durante una grabación sí queda definido por R10.
3. El cierre del WAV mediante señal, la posible pérdida de caracteres o primera tecla y la demora real figuran como incertidumbres en `docs/architecture.md:69-81`; no se impone un objetivo nuevo de latencia ni compatibilidad.
4. El umbral para adoptar un servidor residente no se decide en esta tarea: fase 2 fuera de alcance.

## Próximo paso

1. Ninguno pendiente en esta tarea: cerrada tras el ajuste documental del paso 7 de `flujo-tareas`. El paso siguiente del flujo es el commit sin push (paso 8), a cargo del rol `commit`.
