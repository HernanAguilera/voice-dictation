# TK03 · Dictado con la gráfica integrada

## Estado y estimación

1. Estado: cerrada funcional y documentalmente tras el PASS de la revisión independiente del paso 6.
2. Estimación vigente: **5 puntos especulativos**, revisados y aprobados. Los 8 puntos del registro anterior quedan como historial.
3. Evidencia de cierre (2026-12-27):
   1. V1: dictado de audio público con HOME y runtime aislados, usando el transcriptor v1.9.5 instalado; la misma toma registra fecha y ruta del motor, Radeon `AMD Radeon Graphics (RADV RENOIR)`, `Vulkan0`, ausencia de fallo de inicialización y texto transcrito.
   2. V2: primera instalación del transcriptor v1.9.5 y comprobación final `dictate check` con grabador de prueba; el motor quedó disponible y se detectó `--vad-model`.
   3. V3: lectura de `README.md`, `docs/architecture.md`, `docs/decisions.md`, `docs/installation.md` y `docs/usage.md`; no se ejecutó la actualización documentada.
   4. Ensayos Bash autorizados: TK01 7/7, TK02 3/3 y TK11 PASS. La primera invocación directa devolvió 126 por falta de permiso de ejecución en los scripts; no representa fallos de casos. Con Bash, todos los casos terminaron con salida 0.
   5. F7 manual opcional: no ejecutado por el equipo.
4. Dependencias de otras tareas: TK01 · Dictado local de extremo a extremo, fase 1, y TK02 · Dictado sin texto fantasma y con espacio final, ambas cerradas. TK03 modifica su ejecutable `dictate`.
5. Sprint: asignada al [Sprint 1](../sprints.md#sprint-1--dictado-local-funcional-fase-1) con 5 puntos especulativos.

## Objetivo

Que al dictar con el atajo de la persona usuaria (F7) la transcripción local corra en la gráfica integrada del equipo mediante Vulkan, y que esa instalación se pueda reproducir desde el repositorio y su documentación en el entorno objetivo: Arch Linux o derivado, con pacman. El motivo es la espera entre soltar el atajo y ver el texto: hoy la transcripción corre en el procesador.

## Fuentes y alcance

1. Encargo del usuario, decisiones aprobadas:
   1. Al dictar con F7, la transcripción es local y usa de verdad la gráfica integrada mediante Vulkan.
   2. La instalación es reproducible desde el repositorio y su documentación, en el entorno objetivo.
   3. Las dependencias de compilación `cmake`, `vulkan-headers` y `spirv-headers` las instala la persona usuaria con pacman y sudo, como paquetes del sistema; no se descargan dentro del proyecto.
   4. Fuera de esta tarea: la fase 2 con servidor residente, un umbral rígido de rendimiento, y cualquier cambio en los modos del atajo, la semántica de la captura, el detector de voz, el espacio final o la escritura.
2. Evidencia comunicada por la persona usuaria el 2026-12-27:
   1. Medición, con el mismo dictado de unos 10 s y dos mediciones por versión: whisper.cpp 1.9.5 en ambas, modelo `large-v3-turbo-q5_0`, español, 8 hilos y Silero v6.2.0. En CPU, 11,5–13 s (codificación 8,7–8,9 s; carga del modelo 1,7–3,6 s). Compilado con Vulkan, 2,9–5,0 s (codificación 2,2 s; carga 0,2–1,7 s), con texto idéntico en esa muestra. Es el motivo de la tarea, no un objetivo de demora.
   2. Equipo de la prueba, según encargo y no una máquina limpia: Ryzen 7 5700G con la Radeon integrada. «Vulkan ya funciona: `vulkan-radeon` está instalado y `vulkaninfo` muestra `AMD Radeon Graphics (RADV RENOIR)`»; «`shaderc`, que trae `glslc`, ya está instalado». El paquete `whisper-cpp` de la distribución informa «no GPU found».
3. Documentación oficial de whisper.cpp, `README.md` de la versión 1.9.5, sección «Vulkan GPU support» (`https://github.com/ggml-org/whisper.cpp/blob/v1.9.5/README.md#vulkan-gpu-support`): la compilación con Vulkan es la vía prevista para usar una GPU de cualquier fabricante. Los comandos de compilación no forman parte de esta tarea.
4. La compilación de prueba del 2026-12-27 vive en un directorio temporal de la sesión: no es una instalación del proyecto ni un requisito. La instalación la entrega esta tarea, versionada.
5. Estado del entorno, según encargo: F7 con `start` al pulsar y `stop` al soltar funciona; `~/.local/bin/dictate` resuelve al `dictate` del repositorio, así que cualquier cambio en el árbol de trabajo se aplica al dictado real en el acto.
6. Código de partida: el `dictate` de `3226232`. Resuelve `whisper-cli` por nombre (`dictate:227,367`) y transcribe con una única invocación por dictado, con el detector de voz y con la salida volcada al registro (`dictate:243-244`). No sabe qué binario ejecuta ni en qué dispositivo corre.
7. Documentación de partida, que describe la transcripción en el procesador: `docs/installation.md:11,21-25` (instala el paquete `whisper-cpp` de la distribución), `docs/architecture.md:39,46-47` y `docs/decisions.md:26,36` (corre en el procesador; fase 2 si la demora molesta), `docs/usage.md:40` (demora: pasar a la fase 2) y `README.md:19-20` («No hace falta placa de video: corre en el procesador»).
8. Entregable: lo que la tarea necesite para que `dictate` transcriba con la gráfica integrada, versionado en el repositorio: la instalación reproducible del transcriptor con Vulkan, el ejecutable `dictate` que la usa y la documentación de ambos, usados con el atajo que ya funciona.

## Requisitos y criterios de aceptación

### R1 · Transcripción con la gráfica integrada — funcional

1. Actor: `dictate`. Disparador: `dictate stop` sobre una toma hablada que alcanza `MIN_DURATION_MS`.
2. Precondición: la instalación de R2 está hecha; están disponibles el modelo, el modelo de detección de voz, el micrófono y el controlador Vulkan de la gráfica integrada.
3. Resultado observable: la transcripción corre en la gráfica integrada mediante Vulkan, y el registro de `dictate` (`~/.local/state/voice-dictation/dictate.log`) deja constancia de ello en la entrada de ese dictado. El texto resultante se escribe en la ventana activa como hasta ahora.
4. Fuente: decisión expresa del usuario; `dictate:243-244` (hoy la única invocación de `whisper-cli`, con su salida en el registro).

### R2 · Instalación reproducible desde el repositorio — funcional

1. Actor: persona usuaria. Disparador: seguir los pasos de `docs/installation.md` desde el checkout del repositorio en el entorno objetivo.
2. Precondición: instalados los paquetes del sistema de la restricción 4; destino del motor vacío para la primera instalación; acceso a las descargas que indique la guía, como la del modelo.
3. Resultado observable: al terminar los pasos documentados, el transcriptor con Vulkan queda instalado donde `dictate` lo usa, sin ningún paso manual que no esté documentado; `dictate check` lo informa como disponible y el siguiente dictado cumple R1.
4. Fuente: decisión expresa del usuario; `docs/installation.md:5-25` (hoy instala el paquete `whisper-cpp` de la distribución, que no usa la GPU).

### R3 · Documentación del estado entregado — funcional

1. Actor: persona usuaria. Disparador: leer la documentación para instalar, usar, actualizar o desinstalar.
2. Precondición: ninguna.
3. Resultado observable: `README.md`, `docs/installation.md`, `docs/architecture.md`, `docs/decisions.md` y `docs/usage.md` describen el estado que entregan R1 y R2: qué paquetes del sistema instala la persona usuaria en una máquina limpia, qué instala el repositorio, cómo se comprueba, cómo se actualiza y cómo se desinstala. Ninguno de esos documentos sigue afirmando que la transcripción solo corre en el procesador.
4. Fuente: decisión expresa del usuario; documentación de partida citada en «Fuentes y alcance», punto 7.

## Restricciones

1. Reconocimiento local: el audio no sale del equipo; una sola invocación del transcriptor por dictado, sin servicio residente. Fuente: encargo, TK01 y `docs/architecture.md:9-14,44-47`.
2. Se conservan sin cambio la captura y la semántica de `start`, `stop` y `toggle`, los dos modos del atajo, la supresión de texto sin habla con el detector de voz (`dictate:237-240,243-244`), el espacio final (`dictate:252`), la escritura con `wtype` y el envío opcional (`dictate:155-172`), los descartes por `MIN_DURATION_MS` y los avisos. Fuente: decisión expresa del usuario.
3. Quedan fuera la fase 2 con `whisper-server` residente, las funciones que `docs/architecture.md:9-14` excluye y cualquier umbral rígido de rendimiento: la tarea no fija un objetivo de demora. Fuente: decisión expresa del usuario.
4. Las dependencias de compilación del transcriptor son paquetes del sistema que instala la persona usuaria con pacman y sudo; `cmake`, `vulkan-headers` y `spirv-headers` son los nombrados en el encargo. El repositorio no las incorpora ni las descarga. La instalación documentada cubre los paquetes realmente necesarios en una máquina limpia, sin que esta tarea fije esa lista; hoy el paso 1 de `docs/installation.md:21-25` es el modelo. Fuente: decisión expresa del usuario.
5. El plan de acción fija cómo selecciona `dictate` el transcriptor con Vulkan, qué versión se instala y qué ocurre cuando la gráfica o Vulkan no están disponibles. Por orden expresa en 4F, el `whisper-cpp` de pacman se conserva para el retorno a la versión anterior.
6. Lo que la tarea necesite fuera del código se entrega versionado en el repositorio, no a mano en el entorno local. Fuente: `flujo-tareas`, «Entrega reproducible».
7. R3 alcanza solo la documentación vigente que enumera. Los expedientes de `docs/tasks/`, los planes de `docs/action-plans/` y `docs/sprints.md` son registros del flujo de tareas: esta tarea no los reescribe, y solo toca su propio expediente y su propio registro conforme a `flujo-tareas`. Fuente: revisión de la tarea (paso 2).

## Puntos abiertos y riesgos no bloqueantes

1. La selección del transcriptor, la versión instalada y el comportamiento sin gráfica o sin Vulkan están fijados en el plan; el `whisper-cpp` existente se conserva (restricción 5).
2. La evidencia es una muestra: un dictado de unos 10 s, dos mediciones por versión y texto idéntico. Otros dictados, otros equipos y otros controladores no están observados; la igualdad de texto entre la compilación con Vulkan y la de CPU no está garantizada y no es criterio.
3. La prueba de instalación valida el flujo en un HOME de prueba, no una máquina limpia ni todos los entornos Arch; otros equipos y controladores no se observaron.
4. El procedimiento de actualización quedó documentado y revisado por lectura; no se ejecutó como parte de V3.

## Siguiente paso

1. Hacer el commit local de cierre, sin push.
