#!/bin/bash

if [ "$EUID" -ne 0 ]; then
  echo "[!] Executa com sudo: sudo ./uninstall.sh"
  exit 1
fi

echo "===================================================="
echo " Desinstalador UFW System Tray v2.0 (Python / GTK3) "
echo "===================================================="

echo "[1/4] A encerrar processo e remover arranque automático..."
pkill -f "/usr/local/bin/ufw-tray" 2>/dev/null
rm -f /etc/xdg/autostart/ufw-tray.desktop

echo "[2/4] A remover binário e atalho simbólico..."
rm -f /usr/local/bin/ufw-tray /usr/bin/ufw-tray

echo "[3/4] A remover regras sudoers..."
rm -f /etc/sudoers.d/ufw-tray

echo "[4/4] A limpar configurações e estado persistente..."
rm -rf /var/lib/modo-fw
rm -f /etc/modo-fw.conf

echo "----------------------------------------------------"
read -p "Desejas desativar a firewall UFW também? (s/N): " RESP
if [[ "$RESP" =~ ^[Ss]$ ]]; then
  ufw disable > /dev/null 2>&1
  echo "[!] Firewall UFW desativada."
else
  echo "[+] Firewall UFW mantida no estado atual."
fi

echo "===================================================="
echo " [+] Desinstalação v2.0 concluída com sucesso!      "
echo "===================================================="

