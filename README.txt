================================================================================
  LINUX POST-INSTALL KIT FOR CHUWI Vi10 (CWI505 / Intel Bay Trail)
================================================================================

1. COMPATIBLE HARDWARE (REQUIREMENTS)
--------------------------------------------------------------------------------
This package was built and tested specifically for the following hardware:

  - Model:       Chuwi Vi10 (CWI505) - Pre-September 2015 revision
  - CPU:         Intel Atom Z3736F / Bay Trail (x86_64)
  - BIOS:        InsydeH2O version G1D_S165_205 (set to Windows mode)
  - Wi-Fi / BT:  Broadcom / Ampak AP6212 (BCM43430 Wi-Fi + BCM4343A0 BT)
  - Audio:       Intel SST + Everest ES8316 Codec (bytcht-es8316)
  - Video:       Intel HD Graphics Gen 7 (Bay Trail - i915 / VA-API i965)
  - Touchscreen: ChipOne ICN8505 (disabled by default; see section 5)

BIOS WARNING:
  "boot/acpi_bt.img" contains a patched DSDT table specifically for BIOS
  G1D_S165_205. It is NOT recommended for other board revisions (such as S165C
  or Chuwi Vi10 Pro/Ultimate). If the system fails to boot after applying it,
  hold Shift or tap Esc at startup to open GRUB, press 'e' on your OS entry,
  and remove "/boot/acpi_bt.img" from the "initrd" line.

2. SUPPORTED DISTRIBUTIONS
--------------------------------------------------------------------------------
  - Debian, Ubuntu, Zorin OS, Linux Mint, and derivatives (APT + initramfs-tools)
  - Fedora (DNF + dracut)
  - Arch Linux / Manjaro (Pacman + mkinitcpio)

3. WHAT THE SCRIPT DOES
--------------------------------------------------------------------------------
  1. Installs audio (ES8316 / alsa-ucm), Bluetooth (bluez), firmware, and
     hardware video acceleration (i965-va-driver) packages.
  2. Copies the exact Broadcom AP6212 firmware/NVRAM files to /lib/firmware/brcm/
     so Wi-Fi and Bluetooth work out of the box.
  3. Installs the ACPI patch (boot/acpi_bt.img) to /boot and registers it in GRUB
     via GRUB_EARLY_INITRD_LINUX_CUSTOM (survives kernel updates).
  4. Adds "intel_idle.max_cstate=1" to GRUB to prevent Intel Bay Trail freezes.
  5. Enables "quiet splash", hides the GRUB menu (GRUB_TIMEOUT=0), and preloads
     the Intel "i915" driver (Early KMS) for a clean, fast boot.
  6. Blacklists "chipone_icn8505" to prevent boot errors when the touchscreen
     firmware is not present.

4. USAGE INSTRUCTIONS
--------------------------------------------------------------------------------
  1. Extract the archive and enter the directory:
       tar -xzvf chuwi-vi10-linux.tar.gz
       cd chuwi-vi10-linux

  2. Make the script executable (if needed):
       chmod +x chuwi-vi10-setup.sh

  3. Run the script as root:
       sudo ./chuwi-vi10-setup.sh

     (Optional - to also apply a specific Plymouth boot theme, e.g. "lines"
     on Debian 13):
       sudo ./chuwi-vi10-setup.sh lines

  4. Reboot:
       sudo reboot

  Note: Since the GRUB menu is hidden, hold Shift (or tap Esc) at power-on if
  you ever need to access recovery mode.

5. TOUCHSCREEN NOTE (ChipOne ICN8505)
--------------------------------------------------------------------------------
  The original 34,884-byte factory firmware (icn8505-CHPN0001.fw) for the CWI505
  is not included because it is not publicly available. If you obtain it later,
  place it at:
       firmware/chipone/icn8505-CHPN0001.fw
  and re-run "sudo ./chuwi-vi10-setup.sh". The script will automatically install
  it to /lib/firmware/chipone/ and remove the module blacklist.

6. RECOMMENDED BIOS SETTING (OPTIONAL)
--------------------------------------------------------------------------------
  To hide the Chinese Windows startup logo at power-on:
    Enter BIOS (Esc / F2 with USB keyboard) -> Boot tab -> Quiet Boot: Disabled.
