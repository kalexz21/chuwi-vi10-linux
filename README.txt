================================================================================
  KIT DE POST-INSTALACIÓN PARA LINUX EN CHUWI Vi10 (CWI505 / Intel Bay Trail)
================================================================================

1. HARDWARE COMPATIBLE (REQUISITOS)
--------------------------------------------------------------------------------
Este paquete fue creado y probado específicamente para la siguiente configuración:

  - Modelo:        Chuwi Vi10 (CWI505) - Revisión anterior a septiembre 2015
  - Procesador:    Intel Atom Z3736F / Bay Trail (arquitectura x86_64)
  - BIOS:          InsydeH2O versión G1D_S165_205 (configurado en modo Windows)
  - Wi-Fi / BT:    Broadcom / Ampak AP6212 (BCM43430 Wi-Fi + BCM4343A0 BT)
  - Audio:         Intel SST + Codec Everest ES8316 (bytcht-es8316)
  - Video:         Intel HD Graphics Gen 7 (Bay Trail - driver i915 / VA-API i965)
  - Pantalla táctil: ChipOne ICN8505 (desactivada por defecto; ver sección 5)

ADVERTENCIA SOBRE EL BIOS:
  El archivo "boot/acpi_bt.img" contiene una tabla DSDT parcheada para el BIOS
  G1D_S165_205. NO se recomienda usarlo en otras revisiones de placa (como S165C
  o Chuwi Vi10 Pro/Ultimate). Si el equipo no arranca tras aplicarlo, presiona
  Shift o Esc al encender para entrar a GRUB, pulsa 'e' sobre tu sistema y borra
  "/boot/acpi_bt.img" de la línea "initrd".

2. DISTRIBUCIONES COMPATIBLES
--------------------------------------------------------------------------------
  - Debian, Ubuntu, Zorin OS, Linux Mint y derivadas (APT + initramfs-tools)
  - Fedora (DNF + dracut)
  - Arch Linux / Manjaro (Pacman + mkinitcpio)

3. ¿QUÉ HACE EL SCRIPT?
--------------------------------------------------------------------------------
  1. Instala paquetes de audio (ES8316 / alsa-ucm), Bluetooth (bluez), firmware
     y aceleración de video por hardware (i965-va-driver).
  2. Copia los archivos exactos de firmware/NVRAM de Broadcom AP6212 a
     /lib/firmware/brcm/ (Wi-Fi y Bluetooth funcionando desde el primer inicio).
  3. Instala el parche ACPI (boot/acpi_bt.img) en /boot y lo registra en GRUB
     mediante GRUB_EARLY_INITRD_LINUX_CUSTOM (sobrevive a actualizaciones de kernel).
  4. Agrega "intel_idle.max_cstate=1" en GRUB para evitar congelamientos de
     hardware típicos de Intel Bay Trail.
  5. Activa "quiet splash", oculta el menú de GRUB (GRUB_TIMEOUT=0) y precarga
     el driver Intel "i915" (Early KMS) para un arranque limpio y rápido.
  6. Bloquea el módulo "chipone_icn8505" para evitar errores en el arranque si no
     se cuenta con el firmware táctil.

4. INSTRUCCIONES DE USO
--------------------------------------------------------------------------------
  1. Descomprime el paquete y entra a la carpeta:
       tar -xzvf chuwi-vi10-linux.tar.gz
       cd chuwi-vi10-linux

  2. Da permisos de ejecución al script (si no los tiene):
       chmod +x chuwi-vi10-setup.sh

  3. Ejecuta el script como superusuario:
       sudo ./chuwi-vi10-setup.sh

     (Opcional - solo si deseas aplicar un tema específico de Plymouth, por
     ejemplo "lines" en Debian 13):
       sudo ./chuwi-vi10-setup.sh lines

  4. Reinicia el equipo:
       sudo reboot

  Nota: Como el menú de GRUB queda oculto, si alguna vez necesitas entrar al
  modo recuperación mantén presionada la tecla Shift (o toca Esc) al encender.

5. NOTA SOBRE LA PANTALLA TÁCTIL (ChipOne ICN8505)
--------------------------------------------------------------------------------
  El firmware original de fábrica de 34,884 bytes (icn8505-CHPN0001.fw) para la
  CWI505 no se incluye porque no está disponible públicamente. Si en el futuro
  consigues ese archivo, colócalo en:
       firmware/chipone/icn8505-CHPN0001.fw
  y vuelve a ejecutar "sudo ./chuwi-vi10-setup.sh". El script lo instalará
  automáticamente en /lib/firmware/chipone/ y eliminará el bloqueo del módulo.

6. CONFIGURACIÓN RECOMENDADA EN EL BIOS (OPCIONAL)
--------------------------------------------------------------------------------
  Para evitar el logo de Windows con letras chinas al encender:
    Entrar al BIOS (Esc / F2 con teclado USB) -> Pestaña Boot -> Quiet Boot: Disabled.
