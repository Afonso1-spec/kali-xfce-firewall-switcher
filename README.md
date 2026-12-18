# 🛡️ Kali & Linux UFW Firewall Switcher v2.0 (Python System Tray)

![Preview v2.0](assets/preview-v2.png)

[Português](#-português) | [English](#-english)

---

## 🇵🇹 Português

Aplicação universal na **Bandeja do Sistema (System Tray)** escrita em **Python 3 + GTK3**, compatível com **Kali Linux, Ubuntu, Xubuntu e Linux Mint** (XFCE, GNOME, Cinnamon, MATE).

> 💡 *Procuras a versão leve em Bash exclusiva para o plugin Genmon do XFCE? Muda para a branch [`main`](https://github.com).*

### ✨ Novidades da v2.0 (Python)
* **Menu Suspenso Nativo:** Clica no ícone de escudo junto ao relógio para escolher diretamente entre **🛡️ Modo Seguro**, **⚡ Modo Híbrido** ou **⚠️ Modo Teste**.
* **Compatibilidade Multi-Ambiente:** Funciona sem plugins extras no Kali, Ubuntu e Linux Mint, iniciando automaticamente com a sessão.
* **Temporizador Inteligente (`threading.Timer`):** No Modo Teste, reverte automaticamente para o Modo Seguro após o tempo configurado em `/etc/modo-fw.conf` (`TEMPO_TESTE_MIN`).
* **Estado Persistente:** Guarda o perfil ativo em `/var/lib/modo-fw/estado`.
* **Editor Rápido Integrado:** Abre `/etc/modo-fw.conf` diretamente pelo menu do ícone.

### 🚀 Instalação (Branch v2.0)
```bash
git clone -b v2.0-python https://github.com
cd kali-xfce-firewall-switcher
chmod +x install.sh uninstall.sh ufw_tray.py
sudo ./install.sh
```

### 💻 Uso via Terminal (CLI)
```bash
sudo ufw-tray seguro
sudo ufw-tray hibrido
sudo ufw-tray teste
sudo ufw-tray status
```

### 🗑️ Desinstalação
```bash
sudo ./uninstall.sh
```

### 👤 Autor & Licença
Desenvolvido por **Malungo André** ([Afonso1-spec](https://github.com)) • [Licença MIT](LICENSE).

---

## 🇺🇸 English

Universal **System Tray** application written in **Python 3 + GTK3**, compatible with **Kali Linux, Ubuntu, Xubuntu, and Linux Mint** (XFCE, GNOME, Cinnamon, MATE).

> 💡 *Looking for the lightweight Bash version for XFCE Genmon? Switch to the [`main`](https://github.com) branch.*

### ✨ What's New in v2.0 (Python)
* **Native Dropdown Menu:** Click the tray shield icon to jump directly to **🛡️ Safe Mode**, **⚡ Hybrid Mode**, or **⚠️ Test Mode**.
* **Cross-Desktop Support:** Works out-of-the-box on Kali, Ubuntu, and Linux Mint with automatic session autostart.
* **Smart Auto-Revert (`threading.Timer`):** Automatically restores Safe Mode after the timeout set in `/etc/modo-fw.conf` (`TEMPO_TESTE_MIN`).
* **Persistent State:** Stores active profile in `/var/lib/modo-fw/estado`.
* **Built-in Config Shortcut:** Edit `/etc/modo-fw.conf` directly from the tray menu.

### 🚀 Quick Start (v2.0 Branch)
```bash
git clone -b v2.0-python https://github.com
cd kali-xfce-firewall-switcher
chmod +x install.sh uninstall.sh ufw_tray.py
sudo ./install.sh
```

### 💻 CLI Usage
```bash
sudo ufw-tray seguro
sudo ufw-tray hibrido
sudo ufw-tray teste
sudo ufw-tray status
```

### 🗑️ Uninstallation
```bash
sudo ./uninstall.sh
```

### 👤 Author & License
Created by **Malungo André** ([Afonso1-spec](https://github.com)) • [MIT License](LICENSE).

