# voice-dictation

Dictado por voz para Linux con sway (Wayland). Mantienes pulsado un atajo, hablas, sueltas, y lo que dijiste queda escrito en la ventana que tiene el foco. Está pensado para dictarle los prompts a los agentes que corren en la terminal (OpenCode, Claude Code, Pi) sin teclear.

Todo ocurre en el equipo, sin conexión: la voz no sale de tu computadora.

**Estado:** dictado local implementado; la transcripción usa Vulkan en la Radeon integrada cuando está disponible.

## Cómo funciona

1. **Atajo.** sway ejecuta `dictate start` al pulsar la tecla y `dictate stop` al soltarla.
2. **Grabación.** `pw-record`, de PipeWire, guarda la voz en un archivo WAV de 16 kHz, mono.
3. **Transcripción.** whisper.cpp convierte el audio en texto con el modelo Large v3 Turbo mediante Vulkan en la gráfica integrada.
4. **Escritura.** `wtype` teclea el texto en la ventana activa. Con `SUBMIT` activado, pulsa Intro al final.

## Requisitos

- Arch Linux o derivado (CachyOS), sway, PipeWire y un micrófono.
- Paquetes de los repositorios oficiales: `git`, `curl`, `gcc`, `make`, `cmake`, `vulkan-headers`, `spirv-headers`, `shaderc`, `vulkan-icd-loader`, `vulkan-radeon`, `wtype`, `pipewire-audio` y, opcional, `wl-clipboard`.
- 574 MB de disco para el modelo. La guía de [instalación](docs/installation.md) incluye dependencias, motor Vulkan y configuración.

## Instalación

```sh
sudo pacman -S --needed git curl gcc make cmake vulkan-headers spirv-headers shaderc vulkan-icd-loader vulkan-radeon wtype pipewire-audio wl-clipboard
git clone git@github.com:HernanAguilera/voice-dictation.git
```

Después faltan el modelo, `dictate` en el `PATH` y el atajo en sway: paso a paso en [Instalación](docs/installation.md).

## Uso

1. Deja el cursor donde quieres el texto.
2. Mantén pulsado el atajo, habla y suelta.
3. El texto aparece escrito: revísalo y pulsa Intro, o activa `SUBMIT` para que se envíe solo.

Detalle en [Uso](docs/usage.md).

## Documentación

| Documento | Contenido |
|---|---|
| [Arquitectura](docs/architecture.md) | Flujo, componentes, fases, errores y límites. |
| [Instalación](docs/installation.md) | Requisitos, paso a paso, comprobación y desinstalación. |
| [Configuración](docs/configuration.md) | Opciones, modelos y atajos de sway. |
| [Uso](docs/usage.md) | Cómo dictar y problemas frecuentes. |
| [Decisiones](docs/decisions.md) | Qué se decidió, qué queda abierto y qué alternativas se evaluaron. |
