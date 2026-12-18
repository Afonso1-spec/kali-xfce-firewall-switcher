#!/bin/bash

if [ "$EUID" -ne 0 ]; then
  echo "[!] Por favor, executa o desinstalador com sudo: sudo ./uninstall.sh"
  exit 1
fi

echo "===================================================="
echo " Desinstalador do Gestor Visual de Firewall (UFW)   "
echo "===================================================="

echo "[1/4] A remover os scripts do sistema..."
rm -f /usr/local/bin/modo-fw /usr/local/bin/fw-indicador /usr/local/bin/fw-toggle

echo "[2/4] A remover o atalho simbólico (/usr/bin/modo-fw)..."
rm -f /usr/bin/modo-fw

echo "[3/4] A remover a regra de permissão no sudoers..."
rm -f /etc/sudoers.d/modo-fw

echo "[4/4] A limpar configurações, estado persistente e temporários..."
rm -rf /var/lib/modo-fw
rm -f /etc/modo-fw.conf /tmp/fw-estado /tmp/fw-timer.pid /tmp/fw-expira

echo "----------------------------------------------------"
read -p "Desejas desativar a firewall UFW também? (s/N): " RESP
if [[ "$RESP" =~ ^[Ss]$ ]]; then
  ufw disable > /dev/null 2>&1
  echo "[!] Firewall UFW desativada."
else
  echo "[+] Firewall UFW mantida no estado atual."
fi

echo "===================================================="
echo " [+] Desinstalação concluída com sucesso!           "
echo "===================================================="
