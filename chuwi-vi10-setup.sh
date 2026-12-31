#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Script de post-instalación para Chuwi Vi10 (CWI505 / S165 - Intel Bay Trail)
# Incluye: DSDT/ACPI (acpi_bt.img), Wi-Fi/BT Broadcom AP6212, Audio ES8316,
#          VA-API (i965), estabilidad Bay Trail, Early KMS (i915), GRUB y táctil.
# Compatible con: Debian, Ubuntu, Zorin OS, Mint, Fedora y Arch Linux.
# ==============================================================================

if [[ $EUID -ne 0 ]]; then
  echo "Error: Ejecuta este script con sudo (ej: sudo ./chuwi-vi10-setup.sh)"
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ACPI_SRC="$SCRIPT_DIR/boot/acpi_bt.img"
BRCM_SRC_DIR="$SCRIPT_DIR/firmware/brcm"
TOUCH_FW="$SCRIPT_DIR/firmware/chipone/icn8505-CHPN0001.fw"
GRUB_FILE="/etc/default/grub"
BLACKLIST_FILE="/etc/modprobe.d/blacklist-chipone.conf"

echo "=== Iniciando configuración para Chuwi Vi10 (CWI505 / Bay Trail) ==="

# ------------------------------------------------------------------------------
# 1. Instalar paquetes de audio (ES8316), Bluetooth, firmware y video (VA-API)
# ------------------------------------------------------------------------------
echo "[1/6] Instalando paquetes de hardware (Audio ES8316, BT, VA-API)..."

if command -v apt-get >/dev/null 2>&1; then
  apt-get update
  apt-get install -y alsa-ucm-conf i965-va-driver vainfo bluez || true
  for pkg in linux-firmware firmware-brcm80211 firmware-intel-sound; do
    if apt-cache show "$pkg" >/dev/null 2>&1; then
      apt-get install -y "$pkg" || true
    fi
  done
elif command -v dnf >/dev/null 2>&1; then
  dnf install -y linux-firmware alsa-ucm libva-intel-driver libva-utils bluez || true
elif command -v pacman >/dev/null 2>&1; then
  pacman -Sy --noconfirm --needed linux-firmware alsa-ucm-conf libva-intel-driver libva-utils bluez || true
else
  echo "Aviso: Gestor de paquetes no reconocido. Instala manualmente: alsa-ucm-conf, bluez y driver VA-API i965."
fi

systemctl enable bluetooth 2>/dev/null || true

# ------------------------------------------------------------------------------
# 2. Instalar firmware Broadcom AP6212 (Wi-Fi BCM43430 + Bluetooth BCM4343A0)
# ------------------------------------------------------------------------------
if [[ -d "$BRCM_SRC_DIR" ]] && compgen -G "$BRCM_SRC_DIR/*" >/dev/null; then
  echo "[2/6] Copiando firmware Broadcom (Wi-Fi/BT) a /lib/firmware/brcm/..."
  mkdir -p /lib/firmware/brcm
  cp -f "$BRCM_SRC_DIR"/* /lib/firmware/brcm/
  chmod 644 /lib/firmware/brcm/{BCM4343A0.hcd,brcmfmac43430a0-sdio.bin,brcmfmac43430a0-sdio.txt} 2>/dev/null || true
else
  echo "[2/6] Aviso: No se encontraron archivos en $BRCM_SRC_DIR. Omitiendo copia local de Broadcom."
fi

# ------------------------------------------------------------------------------
# 3. Instalar parche ACPI / DSDT (pines del BIOS) en /boot
# ------------------------------------------------------------------------------
ACPI_INSTALLED=0
if [[ -f "$ACPI_SRC" ]]; then
  echo "[3/6] Instalando parche ACPI ($ACPI_SRC) en /boot/acpi_bt.img..."
  cp -f "$ACPI_SRC" /boot/acpi_bt.img
  chmod 644 /boot/acpi_bt.img
  ACPI_INSTALLED=1
else
  echo "[3/6] Aviso: No se encontró $ACPI_SRC. Omitiendo parche DSDT."
fi

# ------------------------------------------------------------------------------
# 4. Configurar GRUB (Bay Trail cstate, splash, ocultar menú y acpi_bt.img)
# ------------------------------------------------------------------------------
if [[ -f "$GRUB_FILE" ]]; then
  cp "$GRUB_FILE" "${GRUB_FILE}.bak.$(date +%Y%m%d%H%M%S)"
  echo "[4/6] Configurando $GRUB_FILE (respaldo creado)..."

  CURRENT_CMD=$(grep -E '^GRUB_CMDLINE_LINUX_DEFAULT=' "$GRUB_FILE" | sed -E 's/^GRUB_CMDLINE_LINUX_DEFAULT="(.*)"/\1/' || true)

  for param in "quiet" "splash" "intel_idle.max_cstate=1"; do
    if [[ " $CURRENT_CMD " != *" $param "* ]]; then
      CURRENT_CMD="${CURRENT_CMD:+$CURRENT_CMD }$param"
    fi
  done

  if grep -q '^GRUB_CMDLINE_LINUX_DEFAULT=' "$GRUB_FILE"; then
    sed -i -E "s|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT=\"$CURRENT_CMD\"|" "$GRUB_FILE"
  else
    echo "GRUB_CMDLINE_LINUX_DEFAULT=\"$CURRENT_CMD\"" >> "$GRUB_FILE"
  fi

  if grep -q '^GRUB_TIMEOUT=' "$GRUB_FILE"; then
    sed -i -E 's|^GRUB_TIMEOUT=.*|GRUB_TIMEOUT=0|' "$GRUB_FILE"
  else
    echo 'GRUB_TIMEOUT=0' >> "$GRUB_FILE"
  fi

  if grep -q '^GRUB_TIMEOUT_STYLE=' "$GRUB_FILE"; then
    sed -i -E 's|^GRUB_TIMEOUT_STYLE=.*|GRUB_TIMEOUT_STYLE=hidden|' "$GRUB_FILE"
  else
    echo 'GRUB_TIMEOUT_STYLE=hidden' >> "$GRUB_FILE"
  fi

  if [[ "$ACPI_INSTALLED" -eq 1 ]]; then
    sed -i '/^GRUB_EARLY_INITRD_LINUX_CUSTOM=/d' "$GRUB_FILE"
    echo 'GRUB_EARLY_INITRD_LINUX_CUSTOM="acpi_bt.img"' >> "$GRUB_FILE"

    if [[ -f /etc/grub.d/10_linux ]] && ! grep -q "GRUB_EARLY_INITRD_LINUX_CUSTOM" /etc/grub.d/10_linux; then
      echo "Aviso: /etc/grub.d/10_linux en esta distro podría no soportar GRUB_EARLY_INITRD_LINUX_CUSTOM (común en Fedora con BLS)."
    fi
  fi

  if command -v update-grub >/dev/null 2>&1; then
    update-grub
  elif command -v grub2-mkconfig >/dev/null 2>&1 && [[ -d /boot/grub2 ]]; then
    grub2-mkconfig -o /boot/grub2/grub.cfg
  elif command -v grub-mkconfig >/dev/null 2>&1; then
    grub-mkconfig -o /boot/grub/grub.cfg
  else
    echo "Aviso: No se encontró update-grub ni grub-mkconfig. Actualiza GRUB manualmente."
  fi
else
  echo "[4/6] Aviso: No se encontró $GRUB_FILE (¿usas systemd-boot?). Omitiendo GRUB."
fi

# ------------------------------------------------------------------------------
# 5. Táctil ChipOne (ICN8505): instalar firmware si existe, o bloquear módulo
# ------------------------------------------------------------------------------
if [[ -f "$TOUCH_FW" ]]; then
  echo "[5/6] Firmware táctil detectado ($TOUCH_FW). Instalando en /lib/firmware/chipone/..."
  mkdir -p /lib/firmware/chipone
  cp -f "$TOUCH_FW" /lib/firmware/chipone/icn8505-CHPN0001.fw
  chmod 644 /lib/firmware/chipone/icn8505-CHPN0001.fw
  rm -f "$BLACKLIST_FILE"
else
  echo "[5/6] Sin firmware táctil local. Bloqueando chipone_icn8505..."
  echo "blacklist chipone_icn8505" > "$BLACKLIST_FILE"
fi

# ------------------------------------------------------------------------------
# 6. Early KMS (i915), initramfs y tema opcional de Plymouth
# ------------------------------------------------------------------------------
echo "[6/6] Configurando Early KMS (i915) y reconstruyendo initramfs..."

if [[ -f /etc/initramfs-tools/modules ]]; then
  grep -qxF "i915" /etc/initramfs-tools/modules || echo "i915" >> /etc/initramfs-tools/modules
  update-initramfs -u
elif command -v dracut >/dev/null 2>&1; then
  mkdir -p /etc/dracut.conf.d
  echo 'add_drivers+=" i915 "' > /etc/dracut.conf.d/chuwi-i915.conf
  dracut --regenerate-all --force
elif [[ -f /etc/mkinitcpio.conf ]] && command -v mkinitcpio >/dev/null 2>&1; then
  if ! grep -Eq '^MODULES=.*i915' /etc/mkinitcpio.conf; then
    sed -i -E 's/^MODULES=\((.*)\)/MODULES=(\1 i915)/' /etc/mkinitcpio.conf
  fi
  mkinitcpio -P
else
  echo "Aviso: Generador de initramfs no reconocido. Agrega el módulo i915 manualmente."
fi

PLYMOUTH_THEME="${1:-}"
PLYMOUTH_CMD="$(command -v plymouth-set-default-theme || echo /usr/sbin/plymouth-set-default-theme)"

if [[ -n "$PLYMOUTH_THEME" && -x "$PLYMOUTH_CMD" ]]; then
  echo "Aplicando tema de Plymouth: $PLYMOUTH_THEME..."
  "$PLYMOUTH_CMD" -R "$PLYMOUTH_THEME"
fi

echo "=== Listo. Reinicia el equipo para aplicar todos los cambios. ==="
