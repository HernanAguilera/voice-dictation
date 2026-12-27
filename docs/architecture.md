# Arquitectura

Estado: dictado local con Vulkan. TK01 · Dictado local, fase 1 y TK02 · Dictado sin texto fantasma y con espacio final están cerradas.

## Objetivo y alcance

Dictar por voz, en español, un texto que queda escrito en la ventana activa, con envío automático opcional.

Queda fuera, al menos por ahora:

- Reconocer con un servicio en la nube.
- Corregir el texto con un modelo de lenguaje.
- Indicador en pantalla e historial de dictados.
- Escritorios que no sean sway.

## El flujo

```text
tecla pulsada ─► dictate start ─► pw-record ──────────────► take.wav
tecla soltada ─► dictate stop  ─► whisper.cpp (Vulkan) ─► texto ─► wtype ─► ventana activa
                                                        │
                                                        └─► con SUBMIT=true: wtype -k Return
```

1. `dictate start` arranca `pw-record` en segundo plano y anota su identificador de proceso.
2. `dictate stop` detiene la grabación y espera a que el archivo quede cerrado.
3. Si la grabación dura menos que `MIN_DURATION_MS`, se descarta y no se escribe nada.
4. El ejecutable privado de whisper.cpp transcribe el archivo con el modelo y el idioma de la configuración mediante Vulkan.
5. `wtype` teclea el resultado. Si `SUBMIT` es `true`, teclea Intro al final.

El texto va a la ventana que tenga el foco al terminar la transcripción, no a la que lo tenía al empezar a grabar.

## Componentes

| Pieza | Herramienta | Por qué |
|---|---|---|
| Atajo | sway: `bindsym` y `bindsym --release` | El compositor se ocupa del teclado: no hacen falta permisos extra. |
| Grabación | `pw-record` | Ya viene con PipeWire y graba WAV de 16 kHz, mono, que es lo que acepta `whisper-cli`. |
| Transcripción | whisper.cpp v1.9.5 con Vulkan | Reconocimiento local y multilingüe en el ejecutable privado del usuario. |
| Escritura | `wtype` | Escribe texto en cualquier ventana de sway, con acentos y ñ, sin tocar el portapapeles. |
| Respaldo | `wl-copy`, opcional | Si `wtype` falla, el texto queda en el portapapeles. |
| Avisos | `notify-send` | Aviso breve de «Grabando» y «Transcribiendo». Opcional. |

## Fases

- **Fase 1.** Un `whisper-cli` por dictado. Es lo más simple, pero carga el modelo en cada dictado y eso suma demora.
- **Fase 2.** Un `whisper-server` residente, con el modelo siempre cargado, consultado con `curl`. Solo si la demora de la fase 1 molesta.

## Archivos y rutas

| Qué | Ruta |
|---|---|
| Script | `dictate`, en este repositorio, enlazado en `~/.local/bin/dictate` |
| Transcriptor | `~/.local/share/voice-dictation/whisper/v1.9.5/whisper-cli` |
| Configuración | `~/.config/voice-dictation/config` |
| Modelo | `~/.cache/voice-dictation/models/` o la ruta indicada en `MODEL` |
| Grabación temporal | `$XDG_RUNTIME_DIR/voice-dictation/take.wav` |
| Registro | `~/.local/state/voice-dictation/dictate.log` |

## Errores y casos borde

| Situación | Qué hace |
|---|---|
| Grabación más corta que `MIN_DURATION_MS` | La descarta. No escribe nada. |
| La transcripción no devuelve texto | No escribe nada. |
| `wtype` falla | Lo anota en el registro. Si `wl-copy` está instalado, lo copia también al portapapeles. |
| Falta un comando, el modelo o el micrófono | `dictate check` dice cuál falta; `dictate stop` lo anota en el registro. |
| No inicia el motor Vulkan | El registro de la toma conserva la salida y el error del motor; esa toma no se presenta como acelerada. |
| `dictate stop` sin grabación en curso | No hace nada. |

## Límites conocidos

- Nombres de archivos, comandos e identificadores: el modelo suele transcribirlos mal. Conviene escribirlos con el teclado o revisarlos antes de enviar.
- Hablar antes de que la grabación arranque corta las primeras palabras.
- Según las notas de versión de Voxtype 1.3.2, `wtype` manda su primera tecla de una forma que las aplicaciones de XWayland y Electron leen como Escape. No está comprobado en este proyecto.

## Comprobaciones del diseño

La prueba real V2 de [TK01 · Dictado local, fase 1](tasks/TK01-dictado-local-fase-1.md) confirmó que `pw-record` deja un WAV válido al detenerse con una señal, antes de transcribir.

Sin verificar:

- Que `wtype` escriba sin perder caracteres en Alacritty con OpenCode, Claude Code y Pi, y con qué valor de `TYPE_DELAY_MS`.
- La demora real de la fase 1 con el modelo `large-v3-turbo-q5_0`.
- Los formatos de respuesta de `whisper-server`.
