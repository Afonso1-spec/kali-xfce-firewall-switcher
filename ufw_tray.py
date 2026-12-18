#!/usr/bin/env python3
import os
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

SONS = {
    "seguro": "/usr/share/sounds/freedesktop/stereo/complete.oga",
    "hibrido": "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga",
    "teste": "/usr/share/sounds/freedesktop/stereo/dialog-warning.oga",
}


def ler_config():
    config = {"PORTAS_HIBRIDO": "4444/tcp 8080/tcp", "TEMPO_TESTE_MIN": 30}
    if os.path.exists(CONF_FILE):
        with open(CONF_FILE, "r", encoding="utf-8") as f:
            for linha in f:
                linha = linha.strip()
                if not linha or linha.startswith("#") or "=" not in linha:
                    continue
                chave, valor = linha.split("=", 1)
                valor = valor.strip().strip('"').strip("'")
                if chave == "PORTAS_HIBRIDO":
                    config["PORTAS_HIBRIDO"] = valor
                elif chave == "TEMPO_TESTE_MIN" and valor.isdigit():
                    config["TEMPO_TESTE_MIN"] = int(valor)
    return config


def ler_estado():
    if os.path.exists(ESTADO_FILE):
        with open(ESTADO_FILE, "r", encoding="utf-8") as f:
            est = f.read().strip()
            if est in ("seguro", "hibrido", "teste"):
                return est
    return "seguro"


def aplicar_ufw_root(modo):
    if os.geteuid() != 0:
        print("[!] Este comando exige privilégios de root (sudo).")
        sys.exit(1)

    os.makedirs(ESTADO_DIR, exist_ok=True)
    cfg = ler_config()

    def run_ufw(args):
        subprocess.run(["ufw"] + args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    if modo == "seguro":
        run_ufw(["--force", "reset"])
        run_ufw(["default", "deny", "incoming"])
        run_ufw(["default", "allow", "outgoing"])
        run_ufw(["--force", "enable"])
        with open(ESTADO_FILE, "w", encoding="utf-8") as f:
            f.write("seguro\n")
        print("[+] Firewall: MODO SEGURO ativado.")

    elif modo == "hibrido":
        run_ufw(["--force", "reset"])
        run_ufw(["default", "deny", "incoming"])
        run_ufw(["default", "allow", "outgoing"])
        for porta in cfg["PORTAS_HIBRIDO"].split():
            run_ufw(["allow", porta])
        run_ufw(["--force", "enable"])
        with open(ESTADO_FILE, "w", encoding="utf-8") as f:
            f.write("hibrido\n")
        print(f"[*] Firewall: MODO HÍBRIDO ativado ({cfg['PORTAS_HIBRIDO']}).")

    elif modo == "teste":
        run_ufw(["disable"])
        with open(ESTADO_FILE, "w", encoding="utf-8") as f:
            f.write("teste\n")
        print("[!] Firewall: MODO TESTE ativado (desligada).")

    elif modo == "status":
        subprocess.run(["ufw", "status", "verbose"])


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
        if shutil.which("paplay"):
            subprocess.Popen(["paplay", caminho], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        elif shutil.which("play"):
            subprocess.Popen(["play", "-q", caminho], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    def notificar(self, titulo, mensagem, icone, urgencia="normal"):
        if shutil.which("notify-send"):
            subprocess.Popen(["notify-send", "-u", urgencia, "-i", icone, titulo, mensagem])

    def mudar_modo(self, modo):
        self.cancelar_timer()
        subprocess.run(["sudo", "/usr/local/bin/ufw-tray", "--apply", modo], check=False)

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
            self.item_status.set_label(f"Estado Atual: ⚡ HÍBRIDO ({cfg['PORTAS_HIBRIDO']})")
            if notificar:
                self.notificar("⚡ Firewall: MODO HÍBRIDO", f"Portas abertas: {cfg['PORTAS_HIBRIDO']}", "security-medium", "normal")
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
        terminais = ["x-terminal-emulator", "xfce4-terminal", "gnome-terminal", "konsole", "mate-terminal"]
        for term in terminais:
            if shutil.which(term):
                subprocess.Popen([term, "-e", f"sudo nano {CONF_FILE}"])
                return

    def sair(self, _):
        self.cancelar_timer()
        Gtk.main_quit()


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "--apply":
        aplicar_ufw_root(sys.argv[2])
    elif len(sys.argv) == 2 and sys.argv[1] in ("seguro", "hibrido", "teste", "status"):
        aplicar_ufw_root(sys.argv[1])
    else:
        app = FirewallTrayApp()
        Gtk.main()
