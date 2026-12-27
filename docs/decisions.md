# Decisiones

Estado: dictado local con Vulkan. TK01 · Dictado local, fase 1 y TK02 · Dictado sin texto fantasma y con espacio final están cerradas.

## Requisito

Lo que el proyecto tiene que resolver:

| Requisito | Motivo |
|---|---|
| Hablar en vez de teclear los prompts de los agentes que corren en la terminal | Ahorrarse escribirlos. |
| El texto transcrito queda escrito en la ventana del harness | Es donde se usa. |
| El envío puede ser automático o manual | Según se quiera revisar antes de enviar. |

## Diseño implementado

Así se resolvió en la fase 1:

| Decisión | Motivo |
|---|---|
| Todo local, sin conexión | La voz no sale del equipo y no hay servicio ni clave de por medio. |
| Atajo de sway, `pw-record`, whisper.cpp privado compilado con Vulkan y `wtype` | El motor no depende del paquete `whisper-cpp` de la distribución. |
| Un script de shell corto que encadena las piezas | Hay poco que mantener. |
| Escribir tecleando con `wtype`, no pegando | Funciona igual en terminales, Vim y tmux, y no pisa el portapapeles. |
| Los atajos los pone sway | No hacen falta permisos sobre el teclado, como el grupo `input` o `/dev/uinput`. |
| whisper.cpp v1.9.5 compilado con Vulkan, en ruta privada versionada | Usa la gráfica integrada compatible y no sustituye el `whisper-cpp` de pacman, conservado para la versión anterior de `dictate`. |
| Modelo `large-v3-turbo-q5_0` | Multilingüe y 574 MB. |
| Respaldo en el portapapeles si falla la escritura | El dictado no se pierde. Opcional: depende de `wl-copy`. |
| Avisos con `notify-send` | Saber cuándo graba sin mirar otra parte. Opcional. |

## Decisiones de uso y próximo paso

1. El motor se instala en `~/.local/share/voice-dictation/whisper/v1.9.5/`. Si continúa en CPU, el dictado puede producir texto, pero no se atribuye Vulkan; si el proceso del motor falla, se registra el error y no se escribe texto. `no GPU found` del detector de voz es un aviso normal: ese detector usa CPU.
2. El atajo admite mantener pulsado o pulsar dos veces. El modo se elige en sway.
3. La tecla se elige en sway; F7 es un ejemplo, no un valor por defecto de `dictate`.
4. El español es el idioma por defecto (`LANGUAGE=es`); `LANGUAGE=auto` activa la detección automática.
5. Los avisos están activados por defecto (`NOTIFY=true`) y se pueden desactivar.
6. Cuándo pasar a la fase 2, con `whisper-server` residente.

## Alternativas evaluadas

| Aplicación | Por qué no se adoptó |
|---|---|
| Fono | Su instalador dejó las carpetas del usuario en propiedad de root y no pudo guardar la configuración. Su asistente inicial es largo. |
| Voxtype | En Arch solo se consigue por AUR y su modelo multilingüe ocupa 1,6 GB. |
