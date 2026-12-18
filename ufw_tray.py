#!/usr/bin/env python3
import os
import re
import sys
import shutil
import threading
import subprocess
from datetime import datetime, timedelta

import gi
gi.require_version('Gtk', '3.0')
try:
    gi.require_version('AyatanaAppIndicator3', '0.1')
    from gi.repository import AyatanaAppIndicator3 as AppIndicator
except ValueError:
    gi.require_version('AppIndicator3', '0.1')
    from gi.repository import AppIndicator3 as AppIndicator

from gi.repository import Gtk, GLib

CONF_FILE = "/etc/modo-fw.conf"
ESTADO_DIR = "/var/lib/modo-fw"
ESTADO_FILE = os.path.join(ESTADO_DIR, "estado")
UFW_BIN = "/usr/sbin/ufw" if os.path.exists("/usr/sbin/ufw") else "/sbin/ufw"

SONS = {
    "seguro": "/usr/share/sounds/freedesktop/stereo/complete.oga",
    "hibrido": "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga",
    "teste": "/usr/share/sounds/freedesktop/stereo/dialog-warning.oga",
}

PORTA_REGEX = re.compile(r"^(\d{1,5})(?:/(tcp|udp))?$")

def validar_porta(token):
    """Valida estritamente formato porta/protocolo e intervalo 1-65535."""
    match = PORTA_REGEX.match(token)
    if not match:
        return None
    num = int(match.group(1))
    proto = match.group(2)
    if 1 <= num <= 65535:
        return f"{num}/{proto}" if proto else str(num)
    return None

def ler_config():
    config = {"PORTAS_HIBRIDO": ["4444/tcp", "8080/tcp"], "TEMPO_TESTE_MIN": 30}
    if not os.path.exists(CONF_FILE) or os.path.islink(CONF_FILE):
        return config

    with open(CONF_FILE, "r", encoding="utf-8") as f:
        for linha in f:
            linha = linha.strip()
            if not linha or linha.startswith("#") or "=" not in linha:
                continue
            chave, valor = linha.split("=", 1)
            chave = chave.strip()
            valor = valor.strip().strip('"').strip("'")

            if chave == "PORTAS_HIBRIDO":
                portas_validas = []
                for token in valor.split():
                    p = validar_porta(token)
                    if p:
                        portas_validas.append(p)
                config["PORTAS_HIBRIDO"] = portas_validas

            elif chave == "TEMPO_TESTE_MIN" and valor.isdigit():
                minutos = int(valor)
                if 0 <= minutos <= 1440:
                    config["TEMPO_TESTE_MIN"] = minutos
    return config

def ler_estado():
    if os.path.exists(ESTADO_FILE) and not os.path.islink(ESTADO_FILE):
        with open(ESTADO_FILE, "r", encoding="utf-8") as f:
            est = f.read().strip()
            if est in ("seguro", "hibrido", "teste"):
                return est
    return "seguro"

def escrever_estado_seguro(modo):
    os.makedirs(ESTADO_DIR, mode=0o755, exist_ok=True)
    if os.path.islink(ESTADO_FILE):
        os.unlink(ESTADO_FILE)
    tmp_file = f"{ESTADO_FILE}.tmp"
    with open(tmp_file, "w", encoding="utf-8") as f:
        f.write(f"{modo}\n")
    os.chmod(tmp_file, 0o644)
    os.replace(tmp_file, ESTADO_FILE)

def aplicar_ufw_root(modo):
    if os.geteuid() != 0:
        print("[!] Este comando exige privilégios de root (sudo).")
        sys.exit(1)

    if not os.path.exists(UFW_BIN):
        print("[!] Binário UFW não encontrado em /usr/sbin/ufw.")
        sys.exit(1)

    cfg = ler_config()

    def run_ufw(args):
        subprocess.run([UFW_BIN] + args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)

    if modo == "seguro":
        run_ufw(["--force", "reset"])
        run_ufw(["default", "deny", "incoming"])
        run_ufw(["default", "allow", "outgoing"])
        run_ufw(["--force", "enable"])
        escrever_estado_seguro("seguro")
        print("[+] Firewall: MODO SEGURO ativado.")

    elif modo == "hibrido":
        run_ufw(["--force", "reset"])
        run_ufw(["default", "deny", "incoming"])
        run_ufw(["default", "allow", "outgoing"])
        for porta in cfg["PORTAS_HIBRIDO"]:
            run_ufw(["allow", porta])
        run_ufw(["--force", "enable"])
        escrever_estado_seguro("hibrido")
        print(f"[*] Firewall: MODO HÍBRIDO ativado ({' '.join(cfg['PORTAS_HIBRIDO'])}).")

    elif modo == "teste":
        run_ufw(["disable"])
        escrever_estado_seguro("teste")
        print("[!] Firewall: MODO TESTE ativado (desligada).")

    elif modo == "status":
        subprocess.run([UFW_BIN, "status", "verbose"], check=False)

class FirewallTrayApp:
    def __init__(self):
        self.timer = None
        self.expira_em = None

        self.indicator = AppIndicator.Indicator.new(
            "ufw-firewall-switcher",
            "security-high",
            AppIndicator.IndicatorCategory.SYSTEM_SERVICES
        )
        self.indicator.set_status(AppIndicator.IndicatorStatus.ACTIVE)

        self.menu = Gtk.Menu()
        self._construir_menu()
        self.indicator.set_menu(self.menu)

        self.atualizar_interface(ler_estado(), notificar=False)

    def _construir_menu(self):
        self.item_status = Gtk.MenuItem(label="Estado: A carregar...")
        self.item_status.set_sensitive(False)
        self.menu.append(self.item_status)

        self.menu.append(Gtk.SeparatorMenuItem())

        item_seguro = Gtk.MenuItem(label="🛡️ Modo Seguro (Bloquear Tudo)")
        item_seguro.connect("activate", lambda _: self.mudar_modo("seguro"))
        self.menu.append(item_seguro)

        item_hibrido = Gtk.MenuItem(label="⚡ Modo Híbrido (Portas Lab)")
        item_hibrido.connect("activate", lambda _: self.mudar_modo("hibrido"))
        self.menu.append(item_hibrido)

        item_teste = Gtk.MenuItem(label="⚠️ Modo Teste (Desativar UFW)")
        item_teste.connect("activate", lambda _: self.mudar_modo("teste"))
        self.menu.append(item_teste)

        self.menu.append(Gtk.SeparatorMenuItem())

        item_config = Gtk.MenuItem(label="⚙️ Editar Portas e Tempo (/etc/modo-fw.conf)")
        item_config.connect("activate", self.abrir_config)
        self.menu.append(item_config)

        item_sair = Gtk.MenuItem(label="❌ Fechar Ícone")
        item_sair.connect("activate", self.sair)
        self.menu.append(item_sair)

        self.menu.show_all()

    def cancelar_timer(self):
        if self.timer is not None:
            self.timer.cancel()
            self.timer = None
        self.expira_em = None

    def tocar_som(self, modo):
        caminho = SONS.get(modo)
        if not caminho or not os.path.exists(caminho):
            return
        if os.path.exists("/usr/bin/paplay"):
            subprocess.Popen(["/usr/bin/paplay", caminho], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        elif os.path.exists("/usr/bin/play"):
            subprocess.Popen(["/usr/bin/play", "-q", caminho], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    def notificar(self, titulo, mensagem, icone, urgencia="normal"):
        if os.path.exists("/usr/bin/notify-send"):
            subprocess.Popen(["/usr/bin/notify-send", "-u", urgencia, "-i", icone, titulo, mensagem])

    def mudar_modo(self, modo):
        if modo not in ("seguro", "hibrido", "teste"):
            return
        self.cancelar_timer()
        subprocess.run(["/usr/bin/sudo", "/usr/local/bin/ufw-tray", "--apply", modo], check=False)

        cfg = ler_config()
        if modo == "teste" and cfg["TEMPO_TESTE_MIN"] > 0:
            minutos = cfg["TEMPO_TESTE_MIN"]
            self.expira_em = (datetime.now() + timedelta(minutes=minutos)).strftime("%H:%M")
            self.timer = threading.Timer(minutos * 60, self._auto_restaurar)
            self.timer.daemon = True
            self.timer.start()

        self.atualizar_interface(modo, notificar=True)

    def _auto_restaurar(self):
        GLib.idle_add(self.mudar_modo, "seguro")

    def atualizar_interface(self, modo, notificar=True):
        cfg = ler_config()
        portas_str = " ".join(cfg["PORTAS_HIBRIDO"]) if cfg["PORTAS_HIBRIDO"] else "Nenhuma"

        if modo == "seguro":
            self.indicator.set_icon_full("security-high", "Modo Seguro")
            self.indicator.set_label(" SEGURO", "")
            self.item_status.set_label("Estado Atual: 🛡️ SEGURO")
            if notificar:
                self.notificar("🛡️ Firewall: MODO SEGURO", "Proteção máxima ativada.", "security-high", "normal")
                self.tocar_som("seguro")

        elif modo == "hibrido":
            self.indicator.set_icon_full("security-medium", "Modo Híbrido")
            self.indicator.set_label(" HÍBRIDO", "")
            self.item_status.set_label(f"Estado Atual: ⚡ HÍBRIDO ({portas_str})")
            if notificar:
                self.notificar("⚡ Firewall: MODO HÍBRIDO", f"Portas abertas: {portas_str}", "security-medium", "normal")
                self.tocar_som("hibrido")

        elif modo == "teste":
            self.indicator.set_icon_full("security-low", "Modo Teste")
            if self.expira_em:
                self.indicator.set_label(f" TESTE ({self.expira_em})", "")
                self.item_status.set_label(f"Estado Atual: ⚠️ TESTE (até {self.expira_em})")
                msg = f"Desativada até às {self.expira_em} (volta ao Seguro sozinha)."
            else:
                self.indicator.set_label(" TESTE", "")
                self.item_status.set_label("Estado Atual: ⚠️ TESTE (Sem limite)")
                msg = "Proteção totalmente desativada."

            if notificar:
                self.notificar("⚠️ Firewall: MODO TESTE", msg, "security-low", "critical")
                self.tocar_som("teste")

    def abrir_config(self, _):
        terminais = [
            "/usr/bin/x-terminal-emulator",
            "/usr/bin/xfce4-terminal",
            "/usr/bin/gnome-terminal",
            "/usr/bin/konsole",
            "/usr/bin/mate-terminal",
        ]
        for term in terminais:
            if os.path.exists(term):
                subprocess.Popen([term, "-e", f"/usr/bin/sudo /usr/bin/nano {CONF_FILE}"])
                return

    def sair(self, _):
        self.cancelar_timer()

        Gtk.main_quit()

if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "--apply" and sys.argv[2] in ("seguro", "hibrido", "teste"):
        aplicar_ufw_root(sys.argv[2])
    elif len(sys.argv) == 2 and sys.argv[1] in ("seguro", "hibrido", "teste", "status"):
        aplicar_ufw_root(sys.argv[1])
    else:
        app = FirewallTrayApp()
        Gtk.main()
