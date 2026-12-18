# 🛡️ Kali XFCE Firewall Switcher

![Preview](assets/preview.png)

[Português](#-português) | [English](#-english)

---

## 🇵🇹 Português

Alternador visual de perfis **UFW** para o painel **XFCE** (Kali Linux, Xubuntu, Linux Mint), criado para fluxos de pentest.

### ✨ Novidades & Recursos
* **3 Modos (1 Clique):** **🛡️ SEGURO** (bloqueia entradas), **⚡ HÍBRIDO** (abre portas personalizadas) e **⚠️ TESTE** (desativa UFW).
* **Temporizador de Segurança (`TEMPO_TESTE_MIN`):** No Modo Teste, volta automaticamente ao Modo Seguro após o tempo definido (padrão: `30` min).
* **Estado Persistente:** Guarda o perfil ativo em `/var/lib/modo-fw/estado`, mantendo o estado correto mesmo após reiniciar.
* **Configuração (`/etc/modo-fw.conf`):** Define portas (`PORTAS_HIBRIDO`) e tempo (`TEMPO_TESTE_MIN`) sem alterar os scripts.
* **Alertas:** Notificações (`notify-send`) e sons distintos para cada estado.

### 🚀 Instalação & Uso
```bash
git clone https://github.com
cd kali-xfce-firewall-switcher
chmod +x install.sh uninstall.sh && sudo ./install.sh
```
* **Painel XFCE:** Botão direito na barra > *Painel* > *Adicionar Novos Itens* > **Monitor Genérico** > Comando: `/usr/local/bin/fw-indicador` (Período: `2.00s`).
* **Configurar:** `sudo nano /etc/modo-fw.conf`
* **Desinstalar:** `sudo ./uninstall.sh`

### 👤 Autor & Licença
Desenvolvido por **Malungo André** ([Afonso1-spec](https://github.com/Afonso1-spec)) • [Licença MIT](LICENSE).

---

## 🇺🇸 English

Visual **UFW** profile switcher for the **XFCE** panel (Kali Linux, Xubuntu, Linux Mint), built for pentesting workflows.

### ✨ Features
* **3-Mode Cycle:** **🛡️ SAFE** (deny incoming), **⚡ HYBRID** (opens custom ports), and **⚠️ TEST** (disables UFW).
* **Auto-Revert Timer (`TEMPO_TESTE_MIN`):** Automatically restores SAFE mode after the configured timeout in TEST mode (default: `30` min).
* **Persistent State:** Stores active state in `/var/lib/modo-fw/estado` across reboots.
* **Config File (`/etc/modo-fw.conf`):** Customize `PORTAS_HIBRIDO` and `TEMPO_TESTE_MIN` easily.
* **Multisensory Alerts:** Desktop notifications (`notify-send`) and distinct sound cues per mode.

### 🚀 Quick Start
```bash
git clone https://github.com
cd kali-xfce-firewall-switcher
chmod +x install.sh uninstall.sh && sudo ./install.sh
```
* **XFCE Panel:** Right-click panel > *Panel* > *Add New Items* > **Generic Monitor** > Command: `/usr/local/bin/fw-indicador` (Period: `2.00s`).
* **Configure:** `sudo nano /etc/modo-fw.conf`
* **Uninstall:** `sudo ./uninstall.sh`

### 👤 Author & License
Created by **Malungo André** ([Afonso1-spec](https://github.com/Afonso1-spec)) • [MIT License](LICENSE).
