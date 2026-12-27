# Configuración

Estado: fase 1 implementada. TK01 · Dictado local, fase 1 y TK02 · Dictado sin texto fantasma y con espacio final están cerradas y registradas en Git.

## El archivo

`~/.config/voice-dictation/config`. Es un archivo de variables de shell que `dictate` carga al arrancar. Basta con definir lo que cambia respecto de los valores por defecto.

```sh
# ~/.config/voice-dictation/config
LANGUAGE=es
MODEL="$HOME/.cache/voice-dictation/models/ggml-large-v3-turbo-q5_0.bin"
THREADS=8
SUBMIT=false
TYPE_DELAY_MS=10
MIN_DURATION_MS=300
NOTIFY=true
```

## Opciones

| Variable | Por defecto | Qué hace |
|---|---|---|
| `LANGUAGE` | `es` | Idioma que hablas. Con `auto`, el modelo lo detecta en cada dictado. |
| `MODEL` | `~/.cache/voice-dictation/models/ggml-large-v3-turbo-q5_0.bin` | Ruta del modelo de whisper.cpp. |
| `VAD_MODEL` | `~/.cache/voice-dictation/models/ggml-silero-v6.2.0.bin` | Ruta del modelo de detección de voz. Sin él, `dictate` no transcribe. |
| `THREADS` | Un hilo por núcleo físico | Hilos que usa la transcripción. |
| `SUBMIT` | `false` | Con `true`, pulsa Intro al terminar de escribir. |
| `TYPE_DELAY_MS` | `10` | Milisegundos entre tecla y tecla. Súbelo si la aplicación pierde caracteres. |
| `MIN_DURATION_MS` | `300` | Descarta las grabaciones más cortas. |
| `NOTIFY` | `true` | Con `false`, no muestra avisos. |

## Modelos

| Archivo | Tamaño | Cuándo usarlo |
|---|---|---|
| `ggml-large-v3-turbo-q5_0.bin` | 574 MB | Uso normal. |
| `ggml-large-v3-turbo.bin` | 1,6 GB | Más calidad, si hay espacio y la demora extra no importa. |

Los dos son multilingües. Los modelos cuyo nombre termina en `.en` solo entienden inglés: no sirven para este proyecto.

## Atajos en sway

Van en `~/.config/sway/config` y se aplican con `swaymsg reload`.

### Mantener pulsado

Pulsas para empezar y sueltas para terminar.

```text
bindsym F7 exec dictate start
bindsym --release F7 exec dictate stop
```

### Pulsar dos veces

Pulsas para empezar y vuelves a pulsar para terminar.

```text
bindsym F7 exec dictate toggle
```

Usa una tecla que no tengas ya asignada en ese archivo.

## Dónde va cada cosa

| Qué | Ruta |
|---|---|
| Configuración | `~/.config/voice-dictation/config` |
| Modelos | `~/.cache/voice-dictation/models/`, o la ruta de `MODEL` |
| Registro | `~/.local/state/voice-dictation/dictate.log` |
