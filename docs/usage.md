# Uso

Estado: fase 1 implementada. TK01 · Dictado local, fase 1 y TK02 · Dictado sin texto fantasma y con espacio final están cerradas y registradas en Git.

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

## Problemas frecuentes

| Síntoma | Causa probable | Qué hacer |
|---|---|---|
| No aparece nada | Grabación demasiado corta, toma sin habla (se descarta a propósito), sin micrófono o sin modelo | `dictate check` y mirar el registro. |
| Se cortan las primeras palabras | Hablaste antes de que arrancara la grabación | Espera un instante tras pulsar. |
| Faltan caracteres | La aplicación no sigue el ritmo de escritura | Subir `TYPE_DELAY_MS`. |
| Texto sin sentido | Ruido que el detector de voz confunde con habla | Hablar una frase completa, cerca del micrófono. |
| Sale en otro idioma | Detección automática con `LANGUAGE=auto` | Fijar `LANGUAGE=es`. |
| Demora de varios segundos | El modelo se carga en cada dictado | Pasar a la fase 2 de la arquitectura. |
