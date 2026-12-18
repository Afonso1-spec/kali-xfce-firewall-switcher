#!/bin/bash

# Verifica se está a correr com sudo/root
if [ "$EUID" -ne 0 ]; then
  echo "[!] Por favor, executa o desinstalador com sudo: sudo ./uninstall.sh"
  exit 1
fi

echo "===================================================="
echo " Desinstalador do Gestor Visual de Firewall (UFW)   "
echo "===================================================="

echo "[1/4] A remover os scripts do sistema..."
rm -f /usr/local/bin/modo-fw
rm -f /usr/local/bin/fw-indicador
rm -f /usr/local/bin/fw-toggle

echo "[2/4] A remover o atalho simbólico (/usr/bin/modo-fw)..."
rm -f /usr/bin/modo-fw

echo "[3/4] A remover a regra de permissão no sudoers..."
rm -f /etc/sudoers.d/modo-fw

echo "[4/4] A limpar ficheiros temporários de estado..."
rm -f /tmp/fw-estado /tmp/fw-timer.pid /tmp/fw-expira /etc/modo-fw.conf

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
echo " Nota final na interface gráfica (XFCE):"
echo " Se ainda vires o espaço vazio do indicador na barra,"
echo " clica com o botão direito sobre ele > Remover."
echo "===================================================="
