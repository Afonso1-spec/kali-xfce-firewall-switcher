#!/bin/bash
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
  echo "[!] Executa com sudo: sudo ./install.sh"
  exit 1
fi

USUARIO_REAL=${SUDO_USER:-$USER}
if ! id "$USUARIO_REAL" >/dev/null 2>&1; then
  echo "[!] Utilizador inválido: $USUARIO_REAL"
  exit 1
fi
USER_ID=$(id -u "$USUARIO_REAL")

echo "===================================================="
echo " Instalador UFW System Tray v2.0.1 (Hardened)       "
echo " Utilizador: $USUARIO_REAL                          "
echo "===================================================="

echo "[1/5] A instalar dependências Python e GTK..."
apt-get update -qq && apt-get install -y \
  ufw python3 python3-gi gir1.2-gtk-3.0 \
  gir1.2-ayatanaappindicator3-0.1 libnotify-bin \
  sound-theme-freedesktop sox libsox-fmt-all > /dev/null

echo "[2/5] A configurar /etc/modo-fw.conf e /var/lib/modo-fw..."
rm -rf /var/lib/modo-fw
install -d -m 0755 -o root -g root /var/lib/modo-fw

if [ -L /etc/modo-fw.conf ]; then
  rm -f /etc/modo-fw.conf
fi

if [ ! -f /etc/modo-fw.conf ]; then
  cat << 'CONF' > /etc/modo-fw.conf
# Portas abertas no Modo Híbrido (separadas por espaço, formato porta/tcp ou porta/udp)
PORTAS_HIBRIDO="4444/tcp 8080/tcp"

# Tempo máximo (em minutos) no Modo Teste antes de voltar ao Modo Seguro automaticamente (0-1440).
TEMPO_TESTE_MIN=30
CONF
fi
chown root:root /etc/modo-fw.conf
chmod 0644 /etc/modo-fw.conf

echo "[3/5] A instalar aplicação em /usr/local/bin/ufw-tray..."
rm -f /usr/local/bin/ufw-tray /usr/bin/ufw-tray
install -m 0755 -o root -g root ufw_tray.py /usr/local/bin/ufw-tray
ln -s /usr/local/bin/ufw-tray /usr/bin/ufw-tray

echo "[4/5] A configurar regras sudoers restritas (sem wildcard)..."
rm -f /etc/sudoers.d/ufw-tray
cat << EOF > /etc/sudoers.d/ufw-tray
$USUARIO_REAL ALL=(root) NOPASSWD: /usr/local/bin/ufw-tray --apply seguro, /usr/local/bin/ufw-tray --apply hibrido, /usr/local/bin/ufw-tray --apply teste
EOF
chown root:root /etc/sudoers.d/ufw-tray
chmod 0440 /etc/sudoers.d/ufw-tray
visudo -cf /etc/sudoers.d/ufw-tray > /dev/null

rm -f /etc/xdg/autostart/ufw-tray.desktop
cat << 'DESKTOP' > /etc/xdg/autostart/ufw-tray.desktop
[Desktop Entry]
Type=Application
Name=UFW Firewall Switcher
Comment=Alternador visual de perfis da firewall UFW
Exec=/usr/local/bin/ufw-tray
Icon=security-high
Terminal=false
Categories=System;Security;
X-GNOME-Autostart-enabled=true
DESKTOP
chown root:root /etc/xdg/autostart/ufw-tray.desktop
chmod 0644 /etc/xdg/autostart/ufw-tray.desktop

echo "[5/5] A ativar Modo Seguro e iniciar ícone na bandeja..."
/usr/local/bin/ufw-tray --apply seguro > /dev/null

pkill -f "/usr/local/bin/ufw-tray" 2>/dev/null || true
DISPLAY_ATIVO=$(who | awk -v u="$USUARIO_REAL" '$1==u && $5 ~ /^\(:[0-9]+\)$/ {gsub(/[()]/,"",$5); print $5; exit}')
DISPLAY_ATIVO=${DISPLAY_ATIVO:-:0}

sudo -u "$USUARIO_REAL" DISPLAY="$DISPLAY_ATIVO" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$USER_ID/bus" \
  nohup /usr/local/bin/ufw-tray >/dev/null 2>&1 &

echo "===================================================="
echo " [+] Instalação segura concluída!                   "
echo "===================================================="

