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

echo "[2/6] A criar diretório de estado (/var/lib/modo-fw) e configuração..."
mkdir -p /var/lib/modo-fw
chmod 755 /var/lib/modo-fw

if [ ! -f /etc/modo-fw.conf ]; then
  cat << 'CONF' > /etc/modo-fw.conf
# Portas abertas no Modo Híbrido (separadas por espaço)
PORTAS_HIBRIDO="4444/tcp 8080/tcp"

# Tempo máximo (em minutos) no Modo Teste antes de voltar ao Modo Seguro automaticamente.
# Define como 0 para desativar o temporizador.
TEMPO_TESTE_MIN=30
CONF
fi

echo "[3/6] A criar o script principal (/usr/local/bin/modo-fw)..."
cat << 'SCRIPT' > /usr/local/bin/modo-fw
#!/bin/bash

if [ "$EUID" -ne 0 ]; then
  echo "Por favor, executa com sudo: sudo modo-fw [seguro|hibrido|teste|status]"
  exit 1
fi

PORTAS_HIBRIDO="4444/tcp 8080/tcp"
TEMPO_TESTE_MIN=30
[ -f /etc/modo-fw.conf ] && source /etc/modo-fw.conf

ESTADO_FILE="/var/lib/modo-fw/estado"
mkdir -p /var/lib/modo-fw

cancelar_timer() {
  if [ -f /tmp/fw-timer.pid ]; then
    OLD_PID=$(cat /tmp/fw-timer.pid)
    kill "$OLD_PID" 2>/dev/null
    rm -f /tmp/fw-timer.pid /tmp/fw-expira
  fi
}

case "$1" in
  seguro)
    cancelar_timer
    ufw --force reset > /dev/null
    ufw default deny incoming > /dev/null
    ufw default allow outgoing > /dev/null
    ufw --force enable > /dev/null
    echo "seguro" > "$ESTADO_FILE"
    echo "[+] Firewall: MODO SEGURO (Tudo bloqueado)."
    ;;

  hibrido)
    cancelar_timer
    ufw --force reset > /dev/null
    ufw default deny incoming > /dev/null
    ufw default allow outgoing > /dev/null
    for PORTA in $PORTAS_HIBRIDO; do
      ufw allow "$PORTA" > /dev/null
    done
    ufw --force enable > /dev/null
    echo "hibrido" > "$ESTADO_FILE"
    echo "[*] Firewall: MODO HÍBRIDO (Portas abertas: $PORTAS_HIBRIDO)."
    ;;
    
  teste)
    cancelar_timer
    ufw disable > /dev/null
    echo "teste" > "$ESTADO_FILE"
    echo "[!] Firewall: MODO TESTE (Totalmente desativada)."

    if [ "$TEMPO_TESTE_MIN" -gt 0 ] 2>/dev/null; then
      SEGUNDOS=$((TEMPO_TESTE_MIN * 60))
      date -d "+$TEMPO_TESTE_MIN minutes" +"%H:%M" > /tmp/fw-expira
      (
        sleep "$SEGUNDOS"
        if [ "$(cat "$ESTADO_FILE" 2>/dev/null)" = "teste" ]; then
          /usr/local/bin/modo-fw seguro > /dev/null
          USUARIO_ATIVO=$(who | awk '{print $1}' | head -n 1)
          if [ -n "$USUARIO_ATIVO" ]; then
            USER_ID=$(id -u "$USUARIO_ATIVO")
            sudo -u "$USUARIO_ATIVO" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$USER_ID/bus" \
              notify-send -u normal -i security-high "🛡️ Firewall: AUTO-RESTAURADA" "Tempo limite (${TEMPO_TESTE_MIN}m) atingido. Modo Seguro ativado."
            sudo -u "$USUARIO_ATIVO" XDG_RUNTIME_DIR="/run/user/$USER_ID" \
              paplay /usr/share/sounds/freedesktop/stereo/complete.oga >/dev/null 2>&1 &
          fi
        fi
      ) >/dev/null 2>&1 &
      echo $! > /tmp/fw-timer.pid
      echo "[i] Temporizador ativo: volta ao Modo Seguro em $TEMPO_TESTE_MIN minutos."
    fi
    ;;
    
  status)
    ufw status verbose
    if [ -f /tmp/fw-expira ]; then
      echo "Temporizador ativo: restauração automática às $(cat /tmp/fw-expira)"
    fi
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

ESTADO_FILE="/var/lib/modo-fw/estado"

if [ -f "$ESTADO_FILE" ]; then
  ESTADO=$(cat "$ESTADO_FILE")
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
    if [ -f /tmp/fw-expira ]; then
      EXPIRA=$(cat /tmp/fw-expira)
      echo "<txt><span foreground='#e74c3c' weight='bold'>⚠️ TESTE ($EXPIRA)</span></txt>"
      echo "<tool>Modo Teste: Firewall desligada até às $EXPIRA (Clica para Modo Seguro)</tool>"
    else
      echo "<txt><span foreground='#e74c3c' weight='bold'>⚠️ TESTE</span></txt>"
      echo "<tool>Modo Teste: Firewall desligada (Clica para Modo Seguro)</tool>"
    fi
    ;;
esac

echo "<txtclick>/usr/local/bin/fw-toggle</txtclick>"
IND

echo "[5/6] A criar o alternador com som e notificações (/usr/local/bin/fw-toggle)..."
cat << 'TOG' > /usr/local/bin/fw-toggle
#!/bin/bash

PORTAS_HIBRIDO="4444/tcp 8080/tcp"
TEMPO_TESTE_MIN=30
[ -f /etc/modo-fw.conf ] && source /etc/modo-fw.conf

ESTADO_FILE="/var/lib/modo-fw/estado"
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

if [ -f "$ESTADO_FILE" ]; then
  ESTADO=$(cat "$ESTADO_FILE")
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
    if [ "$TEMPO_TESTE_MIN" -gt 0 ] 2>/dev/null; then
      notify-send -u critical -i security-low "⚠️ Firewall: MODO TESTE" "Desativada por ${TEMPO_TESTE_MIN} min (volta ao Modo Seguro automaticamente)."
    else
      notify-send -u critical -i security-low "⚠️ Firewall: MODO TESTE" "Proteção totalmente desativada."
    fi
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

# Limpa vestígio antigo em /tmp se existir e ativa Modo Seguro
rm -f /tmp/fw-estado
/usr/local/bin/modo-fw seguro > /dev/null

echo "===================================================="
echo " [+] Instalação concluída com sucesso! "
echo " Estado persistente guardado em /var/lib/modo-fw/ "
echo "===================================================="
