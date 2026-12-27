# Uso

Estado: dictado local con Vulkan. TK01 · Dictado local, fase 1 y TK02 · Dictado sin texto fantasma y con espacio final están cerradas.

## Dictar

1. Deja el cursor donde quieres el texto: la entrada de OpenCode, Claude Code o Pi, un editor, un cuadro del navegador.
2. Mantén pulsado el atajo, espera un instante y habla.
3. Suelta el atajo. El texto se escribe solo.

No cambies de ventana entre el paso 2 y el 3: el texto va a la ventana que tenga el foco cuando termina la transcripción.

## Enviar o revisar

- Con `SUBMIT=false`, el texto queda escrito y tú pulsa Intro.
- Con `SUBMIT=true`, se envía solo.

Al principio conviene `SUBMIT=false`, para revisar nombres de archivos y comandos antes de enviar.

## Comandos

| Comando | Qué hace |
|---|---|
| `dictate start` | Empieza a grabar. |
| `dictate stop` | Corta la grabación, transcribe y escribe. |
| `dictate toggle` | Hace una cosa u otra, según si hay grabación en curso. |
| `dictate check` | Comprueba los comandos, el modelo, el micrófono y la configuración. |

El registro queda en `~/.local/state/voice-dictation/dictate.log`.

La entrada de cada toma incluye fecha, ruta y salida del motor. Atribuye Vulkan solo si esa entrada muestra los marcadores `ggml_vulkan` y `whisper_backend_init_gpu` y no hay fallo de inicialización. Si el motor continúa en CPU, puede escribir texto, pero esa toma no se considera acelerada; si el proceso falla, registra el error y no escribe. `no GPU found` del detector de voz es normal porque ese detector usa CPU, y no indica un fallo del transcriptor. Consulta [instalación](installation.md) para instalar, actualizar o desinstalar el motor.

## Problemas frecuentes

| Síntoma | Causa probable | Qué hacer |
|---|---|---|
| No aparece nada | Grabación demasiado corta, toma sin habla (se descarta a propósito), sin micrófono o sin modelo | `dictate check` y mirar el registro. |
| Se cortan las primeras palabras | Hablaste antes de que arrancara la grabación | Espera un instante tras pulsar. |
| Faltan caracteres | La aplicación no sigue el ritmo de escritura | Subir `TYPE_DELAY_MS`. |
| Texto sin sentido | Ruido que el detector de voz confunde con habla | Hablar una frase completa, cerca del micrófono. |
| Sale en otro idioma | Detección automática con `LANGUAGE=auto` | Fijar `LANGUAGE=es`. |
| El registro indica que el transcriptor sigue en CPU | Vulkan no se inicializó y whisper.cpp continuó en CPU | El dictado puede escribir texto, pero no se atribuye a Vulkan. |
| Error de inicialización del motor | La gráfica o el controlador Vulkan no está disponible | Revisa el error del motor en el registro y la instalación de Vulkan. |
