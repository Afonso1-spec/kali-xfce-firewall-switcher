#!/bin/bash

if [ "$EUID" -ne 0 ]; then
  echo "[!] Executa com sudo: sudo ./install.sh"
  exit 1
fi

USUARIO_REAL=${SUDO_USER:-$USER}
USER_ID=$(id -u "$USUARIO_REAL")

echo "===================================================="
echo " Instalador UFW System Tray v2.0 (Python / GTK3)    "
echo " Utilizador: $USUARIO_REAL                          "
echo "===================================================="

echo "[1/5] A instalar dependências Python e GTK..."
apt update -qq && apt install -y \
  ufw python3 python3-gi gir1.2-gtk-3.0 \
  gir1.2-ayatanaappindicator3-0.1 libnotify-bin \
  sound-theme-freedesktop sox libsox-fmt-all > /dev/null

echo "[2/5] A configurar /etc/modo-fw.conf e /var/lib/modo-fw..."
mkdir -p /var/lib/modo-fw
chmod 755 /var/lib/modo-fw

if [ ! -f /etc/modo-fw.conf ]; then
  cat << 'CONF' > /etc/modo-fw.conf
# Portas abertas no Modo Híbrido (separadas por espaço)
PORTAS_HIBRIDO="4444/tcp 8080/tcp"

# Tempo máximo (em minutos) no Modo Teste antes de voltar ao Modo Seguro automaticamente.
TEMPO_TESTE_MIN=30
CONF
fi

echo "[3/5] A instalar aplicação em /usr/local/bin/ufw-tray..."
cp ufw_tray.py /usr/local/bin/ufw-tray
chmod +x /usr/local/bin/ufw-tray
ln -sf /usr/local/bin/ufw-tray /usr/bin/ufw-tray

echo "[4/5] A configurar permissões sudoers e arranque automático..."
echo "$USUARIO_REAL ALL=(ALL) NOPASSWD: /usr/local/bin/ufw-tray --apply *" > /etc/sudoers.d/ufw-tray
chmod 0440 /etc/sudoers.d/ufw-tray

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

echo "[5/5] A ativar Modo Seguro e iniciar ícone na bandeja..."
/usr/local/bin/ufw-tray --apply seguro > /dev/null

pkill -f "/usr/local/bin/ufw-tray" 2>/dev/null
sudo -u "$USUARIO_REAL" DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$USER_ID/bus" \
  nohup /usr/local/bin/ufw-tray >/dev/null 2>&1 &

echo "===================================================="
echo " [+] Instalação v2.0 concluída!                     "
echo "===================================================="

