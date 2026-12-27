# Instalación

Estado: dictado local con Vulkan. TK01 · Dictado local, fase 1 y TK02 · Dictado sin texto fantasma y con espacio final están cerradas.

## Requisitos

| Qué | Para qué | Comprobar |
|---|---|---|
| sway | Atajos y escritura en la ventana activa | `sway --version` |
| `pw-record` | Grabar el micrófono | `pw-record --version` (paquete `pipewire-audio`) |
| `git`, `curl` | Obtener el motor y los modelos | `git --version`, `curl --version` |
| `gcc`, `make`, `cmake`, `vulkan-headers`, `spirv-headers`, `shaderc` | Compilar el motor con Vulkan (`shaderc` provee `glslc`) | `gcc --version`, `make --version`, `cmake --version`, `pacman -Q vulkan-headers spirv-headers shaderc` |
| `vulkan-icd-loader`, `vulkan-radeon` | Ejecutar Vulkan en la Radeon | `pacman -Q vulkan-icd-loader vulkan-radeon` |
| `whisper-cli` | Transcribir con Vulkan | `dictate check` |
| `wtype` | Escribir el texto | `wtype` (paquete `wtype`) |
| `wl-copy` | Respaldo en el portapapeles | `wl-copy --version` (paquete `wl-clipboard`) |
| `notify-send` | Avisos. Opcional | `notify-send --version` (paquete `libnotify`) |

`wtype` necesita que el compositor implemente el protocolo de teclado virtual de Wayland. sway lo hace; GNOME y KDE Plasma sobre Wayland, no.

## Pasos

### 1. Paquetes

```sh
sudo pacman -S --needed git curl gcc make cmake vulkan-headers spirv-headers shaderc vulkan-icd-loader vulkan-radeon wtype pipewire-audio wl-clipboard
```

`wl-clipboard` y `libnotify` son opcionales. Para instalar solo el aviso opcional: `sudo pacman -S --needed libnotify`.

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

### 4. Instalar el transcriptor con Vulkan

Desde la carpeta del repositorio:

```sh
./scripts/install-whisper-vulkan
```

El instalador obtiene whisper.cpp v1.9.5, verifica su revisión y compila el ejecutable Vulkan en `~/.local/share/voice-dictation/whisper/v1.9.5/`. No instala paquetes ni reemplaza el `whisper-cpp` del sistema. Si el destino ya existe, se detiene sin sobrescribirlo.

### 5. Poner `dictate` en el `PATH`

Desde la carpeta del repositorio:

```sh
mkdir -p ~/.local/bin
ln -s "$PWD/dictate" ~/.local/bin/dictate
```

### 6. Añadir el atajo en sway

En `~/.config/sway/config`:

```text
bindsym F7 exec dictate start
bindsym --release F7 exec dictate stop
```

Usa una tecla que no tengas ya asignada. Aplica el cambio con `swaymsg reload`.

### 7. Comprobar

```sh
dictate check
```

Tiene que indicar que el transcriptor privado está disponible y que soporta `--vad-model`, además de los modelos, micrófono y configuración. `wl-copy` y `notify-send` son opcionales.

## Probar sin el atajo

Ejecuta lo primero, habla unos segundos y ejecuta lo segundo:

```sh
dictate start
dictate stop
```

## Actualizar

Ejecuta este bloque con Bash desde el repositorio al que apunta el enlace de `dictate`, sin cambios locales.

```bash
(
set -euo pipefail
repo=$(git rev-parse --show-toplevel)
git -C "$repo" fetch origin
revision=$(git -C "$repo" rev-parse --verify 'origin/main^{commit}')
git -C "$repo" merge-base --is-ancestor HEAD "$revision" || {
    printf '%s\n' 'La revisión fijada no permite un avance directo.' >&2
    exit 1
}

# Read only the literal returned by whisper_cli_path; never run dictate.
if ! path=$(git -C "$repo" show "$revision:dictate" | awk '
    /^[[:blank:]]*(function[[:blank:]]+)?whisper_cli_path([[:blank:](]|$)/ {
        if (++count != 1 || $0 != "whisper_cli_path() {") exit 1
        if ((getline) != 1 ||
            $0 !~ /^    printf \047%s\\n\047 ("[$]HOME\/[-[:alnum:]_.\/]+"|~\/[-[:alnum:]_.\/]+)$/) exit 1
        path = $3
        gsub(/"/, "", path)
        if ((getline) != 1 || $0 != "}") exit 1
    }
    END {
        if (count != 1 || path == "") exit 1
        print path
    }
'); then
    printf '%s\n' 'No se pudo identificar una ruta literal única en dictate; no se actualizó.' >&2
    exit 1
fi
case "$path" in
    '$HOME/'*) engine="${HOME:?}/${path#'$HOME/'}" ;;
    '~/'*)     engine="${HOME:?}/${path#'~/'}" ;;
esac

if [[ ! -e $engine && ! -L $engine ]]; then
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    git -C "$repo" show "$revision:scripts/install-whisper-vulkan" > "$tmp/install-whisper-vulkan"
    if ! bash "$tmp/install-whisper-vulkan"; then
        printf '%s\n' 'La instalación del motor falló; no se actualizó.' >&2
        exit 1
    fi
fi
if [[ ! -f $engine || ! -x $engine ]]; then
    printf 'El motor requerido no es un archivo ejecutable: %s\n' "$engine" >&2
    exit 1
fi

git -C "$repo" merge --ff-only "$revision"
)
```

El bloque lee `whisper_cli_path` del `dictate` de la revisión fijada. Para v1.9.5, la fuente declara `"$HOME/.local/share/voice-dictation/whisper/v1.9.5/whisper-cli"`. El bloque resuelve `$HOME/` o `~/` contra tu carpeta personal, sin ejecutar ese código ni pedirte una ruta. Si cambia la forma de declarar la ruta o no puede identificarla sin ambigüedad, se detiene.

Si falta ese archivo, ejecuta el instalador de la misma revisión desde un directorio temporal privado. Si el instalador falla o el archivo requerido no es ejecutable, no cambia el `dictate` activo. Solo con el ejecutable disponible avanza a la revisión fijada, sin otro `pull`. El motor anterior se conserva.

## Desinstalar

1. Quita las dos líneas del atajo de `~/.config/sway/config` y ejecuta `swaymsg reload`.
2. Quita el enlace con `rm -f ~/.local/bin/dictate`.
3. Si ya no se usa, quita el motor propio con `rm -rf ~/.local/share/voice-dictation/whisper/v1.9.5`.
4. Conserva los paquetes del sistema, los modelos compartidos y `~/.config/voice-dictation` salvo que quieras retirarlos por separado.
