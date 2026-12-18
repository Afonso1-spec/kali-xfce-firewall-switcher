#!/bin/bash

if [ "$EUID" -ne 0 ]; then
  echo "[!] Por favor, executa o instalador com sudo: sudo ./install.sh"
  exit 1
fi

USUARIO_REAL=${SUDO_USER:-$USER}

echo "===================================================="
echo " Instalador do Gestor Visual de Firewall (UFW/XFCE) "
echo " Utilizador detetado: $USUARIO_REAL"
echo "===================================================="

echo "[1/6] A instalar dependências (ufw, libnotify, sons)..."
apt update -qq && apt install -y ufw libnotify-bin sound-theme-freedesktop sox libsox-fmt-all > /dev/null

echo "[2/6] A criar ficheiro de configuração (/etc/modo-fw.conf)..."
if [ ! -f /etc/modo-fw.conf ]; then
  cat << 'CONF' > /etc/modo-fw.conf
# Portas abertas no Modo Híbrido (separadas por espaço)
# Exemplo: PORTAS_HIBRIDO="4444/tcp 8080/tcp 80/tcp 9001/tcp"
PORTAS_HIBRIDO="4444/tcp 8080/tcp"
CONF
fi

echo "[3/6] A criar o script principal (/usr/local/bin/modo-fw)..."
cat << 'SCRIPT' > /usr/local/bin/modo-fw
#!/bin/bash

if [ "$EUID" -ne 0 ]; then
  echo "Por favor, executa com sudo: sudo modo-fw [seguro|hibrido|teste|status]"
  exit 1
fi

# Carrega portas personalizadas ou usa padrão
PORTAS_HIBRIDO="4444/tcp 8080/tcp"
[ -f /etc/modo-fw.conf ] && source /etc/modo-fw.conf

case "$1" in
  seguro)
    ufw --force reset > /dev/null
    ufw default deny incoming > /dev/null
    ufw default allow outgoing > /dev/null
    ufw --force enable > /dev/null
    echo "seguro" > /tmp/fw-estado
    echo "[+] Firewall: MODO SEGURO (Tudo bloqueado)."
    ;;

  hibrido)
    ufw --force reset > /dev/null
    ufw default deny incoming > /dev/null
    ufw default allow outgoing > /dev/null
    for PORTA in $PORTAS_HIBRIDO; do
      ufw allow "$PORTA" > /dev/null
    done
    ufw --force enable > /dev/null
    echo "hibrido" > /tmp/fw-estado
    echo "[*] Firewall: MODO HÍBRIDO (Portas abertas: $PORTAS_HIBRIDO)."
    ;;
    
  teste)
    ufw disable > /dev/null
    echo "teste" > /tmp/fw-estado
    echo "[!] Firewall: MODO TESTE (Totalmente desativada)."
    ;;
    
  status)
    ufw status verbose
    ;;
    
  *)
    echo "Uso: sudo modo-fw {seguro|hibrido|teste|status}"
    exit 1
    ;;
esac
SCRIPT

echo "[4/6] A criar o script do painel (/usr/local/bin/fw-indicador)..."
cat << 'IND' > /usr/local/bin/fw-indicador
#!/bin/bash

PORTAS_HIBRIDO="4444/tcp 8080/tcp"
[ -f /etc/modo-fw.conf ] && source /etc/modo-fw.conf

if [ -f /tmp/fw-estado ]; then
  ESTADO=$(cat /tmp/fw-estado)
elif grep -q "ENABLED=yes" /etc/ufw/ufw.conf 2>/dev/null; then
  ESTADO="seguro"
else
  ESTADO="teste"
fi

case "$ESTADO" in
  seguro)
    echo "<txt><span foreground='#2ecc71' weight='bold'>🛡️ SEGURO</span></txt>"
    echo "<tool>Modo Seguro: Todas as entradas bloqueadas (Clica para Modo Híbrido)</tool>"
    ;;
  hibrido)
    echo "<txt><span foreground='#f39c12' weight='bold'>⚡ HÍBRIDO</span></txt>"
    echo "<tool>Modo Híbrido: Portas abertas [$PORTAS_HIBRIDO] (Clica para Modo Teste)</tool>"
    ;;
  teste)
    echo "<txt><span foreground='#e74c3c' weight='bold'>⚠️ TESTE</span></txt>"
    echo "<tool>Modo Teste: Firewall desligada (Clica para Modo Seguro)</tool>"
    ;;
esac

echo "<txtclick>/usr/local/bin/fw-toggle</txtclick>"
IND

echo "[5/6] A criar o alternador com som e notificações (/usr/local/bin/fw-toggle)..."
cat << 'TOG' > /usr/local/bin/fw-toggle
#!/bin/bash

PORTAS_HIBRIDO="4444/tcp 8080/tcp"
[ -f /etc/modo-fw.conf ] && source /etc/modo-fw.conf

SOM_SEGURO="/usr/share/sounds/freedesktop/stereo/complete.oga"
SOM_HIBRIDO="/usr/share/sounds/freedesktop/stereo/message-new-instant.oga"
SOM_TESTE="/usr/share/sounds/freedesktop/stereo/dialog-warning.oga"

tocar_som() {
  if command -v paplay >/dev/null 2>&1; then
    paplay "$1" >/dev/null 2>&1 &
  elif command -v play >/dev/null 2>&1; then
    play -q "$1" >/dev/null 2>&1 &
  fi
}

if [ -f /tmp/fw-estado ]; then
  ESTADO=$(cat /tmp/fw-estado)
elif grep -q "ENABLED=yes" /etc/ufw/ufw.conf 2>/dev/null; then
  ESTADO="seguro"
else
  ESTADO="teste"
fi

case "$ESTADO" in
  seguro)
    sudo /usr/local/bin/modo-fw hibrido
    notify-send -u normal -i security-medium "⚡ Firewall: MODO HÍBRIDO" "Ativa. Portas abertas: $PORTAS_HIBRIDO"
    tocar_som "$SOM_HIBRIDO"
    ;;
  hibrido)
    sudo /usr/local/bin/modo-fw teste
    notify-send -u critical -i security-low "⚠️ Firewall: MODO TESTE" "Proteção totalmente desativada."
    tocar_som "$SOM_TESTE"
    ;;
  teste)
    sudo /usr/local/bin/modo-fw seguro
    notify-send -u normal -i security-high "🛡️ Firewall: MODO SEGURO" "Proteção máxima ativada."
    tocar_som "$SOM_SEGURO"
    ;;
esac
TOG

echo "[6/6] A aplicar permissões, atalhos e regras sudoers..."
chmod +x /usr/local/bin/modo-fw /usr/local/bin/fw-indicador /usr/local/bin/fw-toggle
ln -sf /usr/local/bin/modo-fw /usr/bin/modo-fw

echo "$USUARIO_REAL ALL=(ALL) NOPASSWD: /usr/local/bin/modo-fw" > /etc/sudoers.d/modo-fw
chmod 0440 /etc/sudoers.d/modo-fw

/usr/local/bin/modo-fw seguro > /dev/null

echo "===================================================="
echo " [+] Instalação concluída com sucesso! "
echo " Edita /etc/modo-fw.conf para personalizar portas."
echo "===================================================="
