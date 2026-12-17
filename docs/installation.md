# Instalación

Estado: propuesta de diseño. Sin código implementado.

## Requisitos

| Qué | Para qué | Comprobar |
|---|---|---|
| sway | Atajos y escritura en la ventana activa | `sway --version` |
| `pw-record` | Grabar el micrófono | `pw-record --version` (paquete `pipewire-audio`) |
| `whisper-cli` | Transcribir | `whisper-cli --version` (paquete `whisper-cpp`) |
| `wtype` | Escribir el texto | `wtype` (paquete `wtype`) |
| `wl-copy` | Respaldo en el portapapeles | `wl-copy --version` (paquete `wl-clipboard`) |
| `curl` | Descargar el modelo | `curl --version` |
| `notify-send` | Avisos. Opcional | `notify-send --version` (paquete `libnotify`) |

`wtype` necesita que el compositor implemente el protocolo de teclado virtual de Wayland. sway lo hace; GNOME y KDE Plasma sobre Wayland, no.

## Pasos

### 1. Paquetes

```sh
sudo pacman -S --needed whisper-cpp wtype pipewire-audio wl-clipboard
```

### 2. Clonar el repositorio

```sh
git clone git@github.com:HernanAguilera/voice-dictation.git
```

### 3. Descargar el modelo

```sh
mkdir -p ~/.cache/voice-dictation/models
curl -L -o ~/.cache/voice-dictation/models/ggml-large-v3-turbo-q5_0.bin \
  https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo-q5_0.bin
sha256sum ~/.cache/voice-dictation/models/ggml-large-v3-turbo-q5_0.bin
```

La suma SHA-256, publicada por Hugging Face para ese archivo, debe ser `394221709cd5ad1f40c46e6031ca61bce88931e6e088c188294c6d5a55ffa7e2`.

Ocupa 574 MB. Si tu carpeta personal tiene poco espacio, guárdalo en otra partición y apunta ahí la variable `MODEL`.

### 4. Poner `dictate` en el `PATH`

Desde la carpeta del repositorio:

```sh
mkdir -p ~/.local/bin
ln -s "$PWD/dictate" ~/.local/bin/dictate
```

### 5. Añadir el atajo en sway

En `~/.config/sway/config`:

```text
bindsym F7 exec dictate start
bindsym --release F7 exec dictate stop
```

Usa una tecla que no tengas ya asignada. Aplica el cambio con `swaymsg reload`.

### 6. Comprobar

```sh
dictate check
```

Tiene que indicar que están los comandos, el modelo, el micrófono y la configuración. `wl-copy` y `notify-send` son opcionales: si faltan, `dictate check` lo señala, pero no impiden dictar.

## Probar sin el atajo

Ejecuta lo primero, habla unos segundos y ejecuta lo segundo:

```sh
dictate start
dictate stop
```

## Actualizar

```sh
git pull
```

## Desinstalar

1. Quita las dos líneas del atajo de `~/.config/sway/config` y ejecuta `swaymsg reload`.
2. Ejecuta `rm ~/.local/bin/dictate`.
3. Borra la carpeta del repositorio, el modelo y `~/.config/voice-dictation`.
