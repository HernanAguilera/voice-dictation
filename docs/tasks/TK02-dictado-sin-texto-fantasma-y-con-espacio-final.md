# TK02 · Dictado sin texto fantasma y con espacio final

## Estado y estimación

1. Estado: implementación revisada con V1–V3 aprobadas; pruebas de aceptación reales con F7 cumplidas; cierre funcional y documental completado. Commit de TK02 pendiente.
2. Estimación: **5 puntos, especulativa**. La única tarea completada es TK01 · Dictado local de extremo a extremo, fase 1, con 8 puntos a su vez especulativos: sirve de comparación, no de ancla.
3. Esfuerzo considerado, frente a TK01: alcanza menos, porque cambia un ejecutable que ya existe en lugar de crearlo y reutiliza su coordinación de procesos, su diagnóstico y sus modos de atajo. Suma lo que TK01 no tenía: la supresión tiene que ser fiable y hoy no se sabe qué mecanismo lo consigue con este transcriptor y este micrófono; puede hacer falta un modelo externo local, con su obtención y su comprobación de disponibilidad; y la puesta en marcha exige probarlo con audio real hasta que R1 deje de escribir y R2 siga escribiendo. El cómo puede corregir esta cifra al escribir el plan.
4. Dependencias de otras tareas: TK01 · Dictado local de extremo a extremo, fase 1, cerrada. TK02 modifica su ejecutable `dictate`.

## Objetivo

Que una toma sin habla no escriba nada en la ventana activa y que cada dictado acabe con un espacio, para que dos dictados seguidos en la misma entrada no queden pegados. Texto fantasma: el que escribe el transcriptor cuando en la toma no hay habla. Hoy `dictate` lo teclea y, con `SUBMIT=true`, añade Intro (`write_text` y `transcribe_recording`, `5739550:dictate:117-134,206-209`).

## Fuentes y alcance

1. Encargo del usuario, decisiones aprobadas:
   1. Sin habla, `dictate` no teclea texto ni Intro. Casos observados con el transcriptor y el modelo actuales: 2 s de silencio dan «CC por Antarctica Films Argentina»; 2 s de ruido rosa dan «Gracias.».
   2. «Gracias.» también es habla válida: dictada, se escribe. No se bloquea por su texto.
   3. Con un dictado no vacío, `dictate` teclea un solo espacio final, previo al Intro opcional.
   4. Se conservan la unión de segmentos, la captura y la transcripción locales con una invocación, los dos modos del atajo y el modelo de transcripción.
   5. No se cambian sway, servicios, vocabulario, símbolos ni diccionario.
   6. El cierre espera una comprobación real con F7 a cargo de la persona usuaria, con las dos tomas de la «Condición de entrega».
2. Estado del entorno, según encargo: F7 con `start` al pulsar y `stop` al soltar, y el enlace del ejecutable al repositorio, funcionan; configuración y enlace se confirmaron por lectura. La persona usuaria hizo su toma real de TK01 a las 12:12.
3. Código de partida: el `dictate` del commit `5739550`, la versión entregada por TK01. Las líneas de `dictate` citadas en esta tarea son las de ese commit, no las del árbol de trabajo, que lleva un arreglo en revisión. Una toma que alcanza `MIN_DURATION_MS` se transcribe con una invocación de `whisper-cli` (`transcribe_recording`, `5739550:dictate:184,201-202`), se une en una línea (`5739550:dictate:206-208`) y se escribe si tiene algún carácter que no sea espacio (`write_text`, `5739550:dictate:119`). `dictate` no decide en ningún punto si la toma tiene habla.
4. Entregable: el ejecutable `dictate` de la raíz del repositorio, con los cambios de R1–R3, usado con la instalación y el atajo que ya funcionan.

## Requisitos y criterios de aceptación

### R1 · Toma sin habla — regla de negocio

1. Actor: `dictate`. Disparador: `dictate stop` sobre una toma sin habla que alcanza `MIN_DURATION_MS`.
2. Precondición: están disponibles el micrófono, el modelo y el transcriptor. No depende del valor de `SUBMIT`.
3. Resultado observable: no se teclea texto en la ventana activa ni se envía Intro, con `SUBMIT=false` y con `SUBMIT=true`. Toma sin habla: la que no contiene voz. Se acredita con los dos casos observados, que hoy sí escriben: 2 s de silencio («CC por Antarctica Films Argentina») y 2 s de ruido rosa («Gracias.»).
4. Fuente: decisión expresa del usuario; comportamiento en el código de partida (`write_text` y `transcribe_recording`, `5739550:dictate:117-134,206-209`).

### R2 · «Gracias.» dictado — funcional

1. Actor: `dictate`. Disparador: `dictate stop` sobre una toma hablada que alcanza `MIN_DURATION_MS`, en la que la persona usuaria dice «gracias».
2. Precondición: modelo, transcriptor y escritura disponibles; la ventana destinataria tiene el foco al terminar la transcripción.
3. Resultado observable: la transcripción, hoy «Gracias.», se teclea en esa ventana, seguida del espacio final de R3 y, con `SUBMIT=true`, de Intro. Que el texto coincida con la frase fantasma observada en ruido no la suprime.
4. Fuente: decisión expresa del usuario.

### R3 · Espacio final — funcional

1. Actor: `dictate`. Disparador: una transcripción no vacía de una toma que alcanza `MIN_DURATION_MS`.
2. Precondición: la ventana destinataria tiene el foco al terminar la transcripción y la escritura está disponible.
3. Resultado observable: después del texto se teclea un espacio, y solo uno. Con `SUBMIT=true`, Intro se envía después de ese espacio. Sin dictado no vacío no se teclea ningún espacio: toma sin habla (R1), duración inferior a `MIN_DURATION_MS` o transcripción vacía.
4. Fuente: decisión expresa del usuario; en el código de partida, `write_text` (`5739550:dictate:117-134`) teclea el texto sin nada detrás.

## Restricciones

1. Se conserva la unión de segmentos: una transcripción con varios segmentos se teclea en una sola línea, sin Intro entre segmentos (`transcribe_recording`, `5739550:dictate:206-208`). Fuente: encargo y código de partida.
2. Se conserva la captura y la transcripción locales con una única invocación de `whisper-cli` por dictado, sin enviar el audio a servicios externos (`transcribe_recording`, `5739550:dictate:201-202`). Fuente: encargo y TK01.
3. Se conservan los dos modos del atajo, que comparten la misma finalización: mantener pulsado con `start`/`stop` y dos pulsaciones con `toggle` (`stop_recording` y `dispatch_command`, `5739550:dictate:212-241,319-321`; `docs/configuration.md:41-62`). Fuente: encargo.
4. Se conserva el modelo de transcripción: `MODEL`, con su mismo valor por defecto (`load_config`, `5739550:dictate:23`; `docs/configuration.md:25`). Fuente: encargo.
5. La supresión de R1 no depende del contenido del texto: no hay lista de frases bloqueadas ni filtro de frases. Fuente: decisión expresa del usuario.
6. Sin cambios en la configuración de sway, sin servicios residentes, sin vocabulario de términos para el transcriptor, sin comandos de voz para símbolos y sin diccionario de sustituciones. Fuente: decisión expresa del usuario.
7. El mecanismo de R1 lo decide el plan de acción; esta tarea no lo fija.
8. Lo que la tarea necesite fuera del código se entrega versionado en el repositorio, no a mano en el entorno local. Fuente: `flujo-tareas`, «Entrega reproducible».
9. Quedan fuera la fase 2 y las funciones que `docs/architecture.md:9-14` excluye.

## Condición de entrega

1. Por decisión expresa del usuario, TK02 no cierra hasta que la persona usuaria haya hecho una comprobación real del atajo F7 con la versión entregada, con dos tomas:
   1. Una toma sin habla que alcanza `MIN_DURATION_MS`: no se teclea texto ni se envía Intro.
   2. Un dictado hablado: queda el texto tecleado seguido de un espacio.
2. Pruebas de aceptación comunicadas por la persona usuaria con la versión aplicada: mantuvo F7 dos segundos sin hablar y no se escribió nada; el dictado hablado dejó un espacio antes de la X de comprobación. Ambas pruebas cumplidas.
3. La persona usuaria comunica el resultado de las dos, y debe ser el esperado en ambas para cerrar. El equipo no graba audio ni acciona el atajo.
4. Reproducir ruido rosa y decir «gracias» no se exigen en esta comprobación. R1–R3 siguen intactos y se verifican según el plan de acción, cuyas verificaciones salen solo de ellos.
5. Sustituye, solo para TK02, la regla de `flujo-tareas` que deja las verificaciones manuales como recomendaciones no bloqueantes.

## Puntos abiertos y riesgos no bloqueantes

1. Solo hay dos casos sin habla observados. Otros ruidos, otras frases fantasma y el texto fantasma pegado a habla real en la misma toma, por ejemplo tras una pausa final larga, no están observados ni garantizados y no son criterio.
2. Riesgo del cómo: el mecanismo puede no separar de forma fiable el ruido del habla, puede descartar tomas habladas cortas y puede sumar demora por dictado. No hay objetivo de demora. Si el cómo agrava el trabajo, se corrige la estimación al escribir el plan.
3. Caso borde sin decisión: el texto que R7 de TK01 deja en el portapapeles cuando falla la escritura, con o sin el espacio final. Lo fija el plan.

## Próximo paso

1. Commit de TK02 pendiente. El arreglo previo de F7 también sigue sin commit y es independiente; este cierre no autoriza ese otro commit.
