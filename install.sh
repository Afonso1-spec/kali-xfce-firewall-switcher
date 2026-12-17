#!/bin/bash

# Verifica se está a correr com sudo/root
if [ "$EUID" -ne 0 ]; then
  echo "[!] Por favor, executa o instalador com sudo: sudo ./install.sh"
  exit 1
fi

# Identifica o utilizador real que chamou o sudo
USUARIO_REAL=${SUDO_USER:-$USER}

echo "===================================================="
echo " Instalador do Gestor Visual de Firewall (UFW/XFCE) "
echo " Utilizador detetado: $USUARIO_REAL"
echo "===================================================="

echo "[1/5] A instalar dependências (ufw, libnotify, sons)..."
apt update -qq && apt install -y ufw libnotify-bin sound-theme-freedesktop sox libsox-fmt-all > /dev/null

echo "[2/5] A criar o script principal (/usr/local/bin/modo-fw)..."
cat << 'EOF' > /usr/local/bin/modo-fw
#!/bin/bash

if [ "$EUID" -ne 0 ]; then
  echo "Por favor, executa com sudo: sudo modo-fw [seguro|hibrido|teste|status]"
  exit 1
fi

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
    ufw allow 4444/tcp > /dev/null
    ufw allow 8080/tcp > /dev/null
    ufw --force enable > /dev/null
    echo "hibrido" > /tmp/fw-estado
    echo "[*] Firewall: MODO HÍBRIDO (Portas 4444 e 8080 abertas)."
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
EOF

echo "[3/5] A criar o script do painel (/usr/local/bin/fw-indicador)..."
cat << 'EOF' > /usr/local/bin/fw-indicador
#!/bin/bash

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
    echo "<tool>Modo Híbrido: Portas 4444 e 8080 abertas (Clica para Modo Teste)</tool>"
    ;;
  teste)
    echo "<txt><span foreground='#e74c3c' weight='bold'>⚠️ TESTE</span></txt>"
    echo "<tool>Modo Teste: Firewall desligada (Clica para Modo Seguro)</tool>"
    ;;
esac

echo "<txtclick>/usr/local/bin/fw-toggle</txtclick>"
EOF

echo "[4/5] A criar o alternador com som e notificações (/usr/local/bin/fw-toggle)..."
cat << 'EOF' > /usr/local/bin/fw-toggle
#!/bin/bash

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
    notify-send -u normal -i security-medium "⚡ Firewall: MODO HÍBRIDO" "Ativa, com portas 4444 e 8080 abertas."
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
EOF

echo "[5/5] A aplicar permissões, atalhos e regras sudoers..."
chmod +x /usr/local/bin/modo-fw /usr/local/bin/fw-indicador /usr/local/bin/fw-toggle
ln -sf /usr/local/bin/modo-fw /usr/bin/modo-fw

# Configura sudoers sem senha dinamicamente para o utilizador atual
echo "$USUARIO_REAL ALL=(ALL) NOPASSWD: /usr/local/bin/modo-fw" > /etc/sudoers.d/modo-fw
chmod 0440 /etc/sudoers.d/modo-fw

# Ativa o Modo Seguro por padrão
/usr/local/bin/modo-fw seguro > /dev/null

echo "===================================================="
echo " [+] Instalação concluída com sucesso! "
echo "===================================================="
echo " Passo final na interface gráfica (XFCE):"
echo " 1. Botão direito na barra superior > Painel > Adicionar Novos Itens"
echo " 2. Adiciona 'Monitor Genérico' (Generic Monitor)"
echo " 3. Em Propriedades: Comando = /usr/local/bin/fw-indicador | Período = 2.00"
echo "===================================================="
