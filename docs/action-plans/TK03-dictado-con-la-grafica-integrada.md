# TK03 · Plan de dictado con la gráfica integrada

## Objetivo y estado

1. Entregar el dictado local con Vulkan en la Radeon integrada del Ryzen 7 5700G y una instalación reproducible desde el repositorio. Se mantienen [R1–R3 y las restricciones aprobadas](../tasks/TK03-dictado-con-la-grafica-integrada.md): una invocación por toma, mismo detector de voz, captura, modos del atajo, espacio final, escritura y envío opcional. Sin servicio residente ni umbral de demora.
2. **4F concedida** por el usuario tras el PASS del plan simplificado, con cinco ajustes de ejecución que prevalecen. Se implementa y revisa en el checkout activo; el usuario acepta que F7 puede fallar mientras se edita. No se reabre la revisión del plan. Implementación autorizada, aún no ejecutada por el editor.

## Reestimación

1. **5 puntos especulativos, revisados y aprobados.** Quedan el instalador compilado con dependencias del sistema, el cambio de ruta en `dictate`, el ajuste de tres preparaciones de ensayos existentes, cinco documentos y una instalación seguida de un dictado en el equipo objetivo. Frente a TK02 (5, especulativos), hay más compilación y documentación, pero no se introduce ni ajusta el detector ni se repiten las observaciones de silencio, ruido y voz. Frente a TK01 (8, especulativos), se reutiliza el flujo de captura y escritura y se sustituye el motor. No hay ancla equivalente ni se divide la entrega.
2. **Registro vigente:** Sprint 1 en **18/20** (8 + 5 + 5). Los 8 puntos y 21/20 del registro anterior quedan como historial; la admisión original fue de 5 puntos y 18/20. Corresponden `coder-medium` y `reviewer-high`.

## Cómo aprobado en 4F

1. **Instalación privada (R2).** Añadir `scripts/install-whisper-vulkan` en Bash. Compilar con Vulkan el tag oficial `v1.9.5`, fijado a `d1be6fde11ac6e0407606b4e42fe72d34add8037`, y dejar el ejecutable en `$HOME/.local/share/voice-dictation/whisper/v1.9.5/whisper-cli`. Las bibliotecas propias de whisper.cpp van enlazadas en ese binario; el cargador Vulkan es del sistema. No instalar paquetes desde el script, sustituir el transcriptor de pacman, añadir opciones de configuración ni cambiar el `PATH` del usuario.
2. **Una ruta para transcribir y comprobar (R1–R2).** En `dictate`, compartir la resolución de esa ruta entre `transcribe_recording` y `check_availability`. Si el fichero falta o no es ejecutable, registrar `Vulkan transcriber missing or not executable: <ruta>` y no escribir; no buscar otro motor en `PATH`. `check` informa si ese ejecutable está disponible; comprueba que arranca con `--help` y muestra `--vad-model`, sin presentar esto como verificación de Vulkan. En cada toma, conservar fecha, ruta y salida del transcriptor en el registro, incluidos los mensajes del motor y sus errores. No cambiar los argumentos de la transcripción.
3. **Interpretación del registro.** Conservar el comportamiento del binario si continúa en CPU, sin presentar ese dictado como acelerado. El anuncio de Vulkan precede a la inicialización: un fallo de inicialización del motor invalida esa toma para V1. El `no GPU found` del detector de voz, que usa CPU en v1.9.5, no es un fallo del motor de transcripción.
4. **Paquetes del producto.** Documentar para una máquina limpia `git` y `curl` para fuentes y modelos; `gcc`, `make`, `cmake`, `vulkan-headers`, `spirv-headers`, `shaderc` (provee `glslc`) y `vulkan-icd-loader` para construir; el cargador y `vulkan-radeon` para ejecutar en la Radeon. Mantener sway, `pipewire-audio`, `wtype` y los auxiliares opcionales de la guía, con acceso ordinario a la gráfica. Para futuras instalaciones, la persona usuaria instala los paquetes que falten con pacman y sudo. En este equipo el usuario confirmó todos los requisitos, incluidos `cmake`, `vulkan-headers` y `spirv-headers` por `pacman -Q`. No ejecutar pacman.

## Pasos de implementación

1. **Trabajar en el checkout activo.** Implementar, verificar y revisar ahí, sin clonar el proyecto ni crear otro árbol de trabajo. Registrar la referencia Git de partida y preservar los cambios locales y la planificación; si un cambio ajeno se solapa con lo que hay que editar, no sobrescribirlo. El `dictate` enlazado por F7 cambia en cuanto se edita: no hay fase aparte de activación.
2. **Implementar el instalador en el checkout activo.** El siguiente `git clone` es solo para obtener la fuente oficial de whisper.cpp. En un directorio de compilación nuevo, sin sudo:

   ```bash
   git clone --depth 1 --branch v1.9.5 https://github.com/ggml-org/whisper.cpp.git "$work/whisper.cpp"
   git -C "$work/whisper.cpp" rev-parse HEAD
   ```

   Si la revisión no coincide con la fijada arriba, detener el instalador. Desde la raíz de las fuentes:

   ```bash
   cmake -B build -DGGML_VULKAN=1 -DBUILD_SHARED_LIBS=OFF
   cmake --build build -j --config Release --target whisper-cli
   ```

   Tras una compilación correcta, instalar `build/bin/whisper-cli` como ejecutable en la ruta privada. Si ya existe el destino, informar y no sobrescribirlo. Una descarga o compilación fallida no instala nada; ante un error de la copia, retirar solo el fichero incompleto creado por esa ejecución.
3. **Adaptar `dictate` y las preparaciones existentes.** Aplicar el cambio de ruta y de diagnóstico descrito arriba, sin modificar `start`, `stop`, `toggle`, captura ni escritura. Para mantener compatibles `tests/TK01-logic.sh`, `tests/TK02-logic.sh` y `tests/TK11-stop-race.sh`, ubicar su sustituto o envoltura del motor en la ruta privada de su `HOME` de prueba y ajustar las referencias de permisos y retirada. TK01 R7 busca el nuevo diagnóstico literal con esa ruta y sigue esperando error sin escritura. En TK02, R1/R2 reciben como argumentos las tres rutas absolutas (motor, modelo principal y modelo auxiliar); R3 sigue simulado con dos ficheros legibles de prueba y no requiere esos argumentos, motor real ni descargas. No añadir casos ni hacer obligatorios estos ensayos.
4. **Actualizar los cinco documentos.**
   1. `README.md`: declarar el dictado en la Radeon con Vulkan y enlazar la guía.
   2. `docs/installation.md`: listar los paquetes del producto para máquina limpia, distinguir los opcionales y conservar la descarga de los dos modelos con sus sumas publicadas. Describir el instalador, la comprobación con `dictate check`, el enlace y el atajo para una instalación nueva, la actualización (instalar la versión del motor requerida antes de cambiar el `dictate` activo) y la desinstalación de los componentes propios sin borrar paquetes, modelos ni configuración compartidos por defecto.
   3. `docs/architecture.md`: identificar la ruta privada, Vulkan y el registro por toma; mantener un proceso por dictado.
   4. `docs/decisions.md`: registrar la versión fija y el comportamiento sin gráfica, sin depender del paquete `whisper-cpp` de la distribución.
   5. `docs/usage.md`: señalar el registro para distinguir una toma con Vulkan de un fallo de inicialización, y enlazar instalación, actualización y desinstalación.
5. **Verificar en el equipo del usuario.** Ejecutar V2, V1 y V3, en ese orden, desde el checkout activo y sin accionar F7 para las verificaciones. No instalar ni retirar paquetes. La observación demuestra la primera instalación del motor y el dictado en el equipo que se usará, no una instalación en un sistema recién instalado.

## Verificaciones: lista cerrada

Preparación de V1: usar `HOME` y `XDG_RUNTIME_DIR` temporales para aislar la toma y el registro. En la ruta privada equivalente bajo el `HOME` temporal, enlazar el ejecutable instalado por V2 en el hogar real; no reinstalar ni compilar para V1. Usar los modelos de prueba según la guía y `samples/jfk.wav` de la misma fuente oficial usada por el instalador; mantener la muestra accesible hasta terminar V1. Configurar solo en el hogar temporal `LANGUAGE=en` y `NOTIFY=false`. Para V1/V2, si se necesitan sustitutos, limitarse a micrófono y teclado: `pw-record` copia el WAV al fichero solicitado y `wtype` recibe la salida sin escribir en el escritorio. No sustituir las demás herramientas.

1. **V1 — R1, hecho del entorno (tabla B: observación técnica).** Con la instalación de V2 y el sustituto de `pw-record`, ejecutar `./dictate start`. `take.wav` se crea vacío: su existencia no confirma que la copia haya terminado. Antes de parar, esperar a que hayan pasado más de los 300 ms mínimos de la toma y a que `$XDG_RUNTIME_DIR/voice-dictation/finished` contenga `0`: `dictate` escribe ese estado después de `wait`, cuando el sustituto ha terminado de copiar el WAV. Si el sustituto falla, no seguir con esa toma. Ejecutar `./dictate stop` una sola vez. La toma devuelve texto y en su registro aparecen la Radeon integrada y el uso de Vulkan, sin fallo de inicialización del motor. Marcadores observados aportados por el usuario: `ggml_vulkan: 0 = AMD Radeon Graphics (RADV RENOIR)` y `whisper_backend_init_gpu: device 0: Vulkan0 (type: 2)`. No se añade ninguna instrumentación ni se repite la toma.
2. **V2 — R2, hecho del entorno (tabla B: observación técnica).** El implementador ejecuta `./scripts/install-whisper-vulkan` desde el checkout activo, con el `HOME` real y los requisitos ya instalados. Según el usuario, `~/.local/share/voice-dictation/whisper/v1.9.5/` no existe: es una primera instalación con destino vacío. El instalador termina correctamente y `./dictate check`, con el mismo `HOME`, informa disponible el motor privado. Guardar la salida de ambos pasos; no exigir al usuario que compruebe en privado su configuración o sus modelos. V1 usa el mismo ejecutable; no se transcribe otra vez para V2.
3. **V3 — R3, lectura directa de la entrega.** Leer los cinco documentos del paso 4 como conjunto: paquetes de una máquina limpia, qué instala el repositorio, comprobación, actualización y desinstalación. Ninguno mantiene que el dictado solo corre en CPU.

## Revisión, ajuste documental y commit

1. **Paso 6:** revisar la implementación en el checkout activo y la evidencia de V1–V3. Para V2 comprobar la evidencia de la primera instalación: no exigir repetir el instalador en el hogar real ya instalado. Sin PASS, corregir según la revisión; no cerrar ni hacer commit.
2. **Paso 7:** tras el PASS, ajustar la ficha y el sprint. Preservar el material de planificación y los cambios ajenos.
3. **Paso 8:** registrar solo los cambios de TK03 en un commit, sin push ni cambios ajenos. No hay publicación ni activación aparte.
4. **Ante un fallo:** volver por Git a la versión anterior de `dictate`, que usa el `whisper-cpp` de pacman todavía instalado, sin reinstalar ni recompilar. Antes del commit, restaurar desde la referencia de partida solo las ediciones propias de producto de TK03; después del commit, revertir solo el commit de TK03. Esta operación reemplaza cambios propios de la tarea; si hay cambios ajenos solapados, detenerse e informar sin forzar la restauración. No borrar el motor privado, modelos o paquetes ni tocar el enlace.
5. Probar F7 tras terminar la edición es opcional y no bloquea el cierre. No hay `AGENTS.md` que fije comprobaciones adicionales; los ensayos históricos no forman parte de V1–V3 y solo se ejecutan si el usuario los añade al cierre.

## Próximo paso

1. Implementar con los ajustes aprobados en 4F; después revisar la implementación, ajustar la documentación y hacer el commit sin push. No solicitar otra revisión del plan.

## Evidencia y fuentes

1. Aprobación expresa 4F: uso del checkout activo, instalación con el hogar real, requisitos confirmados, destino inicialmente vacío según el usuario, verificación con el mismo motor y vuelta a la versión de pacman por Git si falla. La medición anterior en v1.9.5 (2,9–5,0 s en Vulkan frente a 11,5–13 s en CPU, misma muestra y texto) es motivación histórica, no evidencia de esta entrega ni requisito de demora.
2. Consultas previas de Context7: [README oficial v1.9.5, Vulkan](https://github.com/ggml-org/whisper.cpp/blob/v1.9.5/README.md#vulkan-gpu-support), `BUILD_SHARED_LIBS`, `cmake --build --target` y [ArchWiki, Vulkan](https://wiki.archlinux.org/title/Vulkan#Installation). [Etiqueta oficial resuelta](https://api.github.com/repos/ggml-org/whisper.cpp/git/tags/d2a764c648779feb36d44363f212a29b00aad1af) a `d1be6fde11ac6e0407606b4e42fe72d34add8037`. El [CMake de Vulkan](https://github.com/ggml-org/whisper.cpp/blob/v1.9.5/ggml/src/ggml-vulkan/CMakeLists.txt#L9-L14) requiere `glslc` y `SPIRV-Headers`. La fuente oficial distingue [selección e inicialización](https://github.com/ggml-org/whisper.cpp/blob/v1.9.5/src/whisper.cpp#L1302-L1368) y [detector en CPU](https://github.com/ggml-org/whisper.cpp/blob/v1.9.5/src/whisper.cpp#L4814-L4822).
3. Repositorio: `dictate:208–253` (transcripción y escritura), `dictate:255–330` (final de toma), `dictate:333–408` (`check` y captura de diagnóstico), `docs/installation.md:21–103,114–124` (paquetes, modelos, enlace y ciclo de instalación).
