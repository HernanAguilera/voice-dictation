# Instalación

Estado: fase 1 implementada. TK01 · Dictado local, fase 1 y TK02 · Dictado sin texto fantasma y con espacio final están cerradas y registradas en Git.

## Requisitos

| Qué | Para qué | Comprobar |
|---|---|---|
| sway | Atajos y escritura en la ventana activa | `sway --version` |
| `pw-record` | Grabar el micrófono | `pw-record --version` (paquete `pipewire-audio`) |
| `whisper-cli` | Transcribir | `whisper-cli --help 2>&1 \| grep -- '--vad-model'` (paquete `whisper-cpp`) |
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

### Modelo auxiliar de detección de voz

```sh
(
url=https://huggingface.co/ggml-org/whisper-vad/resolve/9ffd54a1e1ee413ddf265af9913beaf518d1639b/ggml-silero-v6.2.0.bin
dir=~/.cache/voice-dictation/models
file=ggml-silero-v6.2.0.bin
sum=2aa269b785eeb53a82983a20501ddf7c1d9c48e33ab63a41391ac6c9f7fb6987
mkdir -p "$dir"
if [[ -e "$dir/$file" ]]; then
    if [[ $(sha256sum "$dir/$file" | cut -d' ' -f1) == "$sum" ]]; then
        echo 'Modelo auxiliar ya presente y correcto: se reutiliza'
    else
        echo 'Modelo auxiliar presente pero distinto: se conserva' >&2; exit 1
    fi
else
    tmp=$(mktemp "$dir/.ggml-silero-v6.2.0.XXXXXX")
    if ! curl -fsSL -o "$tmp" "$url"; then rm -f "$tmp"; echo 'Descarga fallida' >&2; exit 1; fi
    if [[ $(stat -c %s "$tmp") != 885098 || $(sha256sum "$tmp" | cut -d' ' -f1) != "$sum" ]]; then
        rm -f "$tmp"; echo 'Tamaño o suma incorrectos' >&2; exit 1
    fi
    mv -n "$tmp" "$dir/$file"
    if [[ -e "$tmp" ]]; then echo 'No se publicó: ya existía el fichero' >&2; exit 1; fi
    echo 'Modelo auxiliar descargado y verificado'
fi
sha256sum "$dir/$file"
)
```

Si el archivo ya existe y coincide, se reutiliza; si existe y no coincide, se conserva y la instalación se detiene.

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
