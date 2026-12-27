# Decisiones

Estado: fase 1 implementada. TK01 · Dictado local, fase 1 y TK02 · Dictado sin texto fantasma y con espacio final están cerradas y registradas en Git.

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
| Cuatro piezas: atajo de sway, `pw-record`, `whisper-cpp` y `wtype` | Cada una hace una cosa y todas están al alcance sin AUR. |
| Un script de shell corto que encadena las piezas | Hay poco que mantener. |
| Escribir tecleando con `wtype`, no pegando | Funciona igual en terminales, Vim y tmux, y no pisa el portapapeles. |
| Los atajos los pone sway | No hacen falta permisos sobre el teclado, como el grupo `input` o `/dev/uinput`. |
| Modelo `large-v3-turbo-q5_0` | Multilingüe, 574 MB, y corre en el procesador. |
| Respaldo en el portapapeles si falla la escritura | El dictado no se pierde. Opcional: depende de `wl-copy`. |
| Avisos con `notify-send` | Saber cuándo graba sin mirar otra parte. Opcional. |

## Decisiones de uso y próximo paso

1. El atajo admite mantener pulsado o pulsar dos veces. El modo se elige en sway.
2. La tecla se elige en sway; F7 es un ejemplo, no un valor por defecto de `dictate`.
3. El español es el idioma por defecto (`LANGUAGE=es`); `LANGUAGE=auto` activa la detección automática.
4. Los avisos están activados por defecto (`NOTIFY=true`) y se pueden desactivar.
5. Cuándo pasar a la fase 2, con `whisper-server` residente.

## Alternativas evaluadas

| Aplicación | Por qué no se adoptó |
|---|---|
| Fono | Su instalador dejó las carpetas del usuario en propiedad de root y no pudo guardar la configuración. Su asistente inicial es largo. |
| Voxtype | En Arch solo se consigue por AUR y su modelo multilingüe ocupa 1,6 GB. |
