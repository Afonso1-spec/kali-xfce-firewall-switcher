# 🛡️ Kali XFCE Firewall Switcher (UFW Visual Toggle)

![Kali XFCE Firewall Switcher Preview](assets/preview.png)

[Português](#-português) | [English](#-english)

---

## 🇵🇹 Português

Um alternador rápido, visual e multissensorial de estados da firewall (**UFW**) integrado diretamente na barra superior do ambiente **XFCE** (Kali Linux, Xubuntu, Linux Mint XFCE), desenhado para fluxos de trabalho de **Pentest e Auditoria de Segurança**.

### ✨ Funcionalidades
* **Ciclo de 3 Modos com 1 Clique:**
  * 🛡️ **SEGURO (`seguro`):** Firewall ativa; bloqueia todas as ligações de entrada (*deny incoming*) e permite saídas.
  * ⚡ **HÍBRIDO (`hibrido`):** Firewall ativa, abrindo apenas portas específicas para *reverse shells* e servidores locais (`4444/tcp` e `8080/tcp`).
  * ⚠️ **TESTE (`teste`):** Firewall desativada para testes abertos sem restrições de rede.
* **Indicador em Tempo Real:** Exibe o estado atual com cores distintas diretamente no painel superior via `xfce4-genmon-plugin`.
* **Feedback Visual e Sonoro:** Dispara notificações no ecrã (`notify-send`) e reproduz alertas sonoros distintos para cada modo.
* **Execução Sem Atrito:** Configura automaticamente permissões restritas no `/etc/sudoers.d/` para alternar estados sem pedir palavra-passe a cada clique.

### 🚀 Instalação Rápida

1. Clona o repositório e entra na pasta:
   ```bash
   git clone https://github.com
   cd kali-xfce-firewall-switcher
   ```

2. Executa o instalador com `sudo`:
   ```bash
   chmod +x install.sh uninstall.sh
   sudo ./install.sh
   ```

### 🖥️ Configuração no Painel XFCE (Passo Único)
1. Clica com o **botão direito** na barra superior > **Painel** > **Adicionar Novos Itens...**
2. Procura e adiciona o **Monitor Genérico** (*Generic Monitor*).
3. Clica com o **botão direito** no item adicionado > **Propriedades**:
   * **Comando:** `/usr/local/bin/fw-indicador`
   * **Rótulo:** Desmarcado
   * **Período (s):** `2.00`

### 💻 Uso via Terminal (Opcional)
Também podes controlar os modos diretamente pela linha de comandos:
```bash
sudo modo-fw seguro
sudo modo-fw hibrido
sudo modo-fw teste
sudo modo-fw status
```

### 🗑️ Desinstalação
Para remover todos os scripts, atalhos e regras de `sudoers` de forma limpa:
```bash
sudo ./uninstall.sh
```

---

## 🇺🇸 English

A fast, visual, and multisensory **UFW** firewall state switcher integrated directly into the **XFCE** top panel (Kali Linux, Xubuntu, Linux Mint XFCE), tailored for **Penetration Testing and Security Auditing** workflows.

### ✨ Features
* **1-Click 3-Mode Cycle:**
  * 🛡️ **SAFE (`seguro`):** Firewall active; blocks all incoming connections and allows outgoing traffic.
  * ⚡ **HYBRID (`hibrido`):** Firewall active, opening only specific ports for reverse shells and local listeners (`4444/tcp` and `8080/tcp`).
  * ⚠️ **TEST (`teste`):** Firewall disabled for unrestricted network testing.
* **Real-Time Panel Indicator:** Displays the active profile with color-coded badges on the top bar via `xfce4-genmon-plugin`.
* **Visual & Audio Feedback:** Triggers desktop notifications (`notify-send`) with distinct alert sounds for each mode.
* **Frictionless Switching:** Automatically configures restricted `/etc/sudoers.d/` permissions to toggle states without password prompts.

### 🚀 Quick Installation

1. Clone the repository and enter the directory:
   ```bash
   git clone https://github.com
   cd kali-xfce-firewall-switcher
   ```

2. Run the installer with `sudo`:
   ```bash
   chmod +x install.sh uninstall.sh
   sudo ./install.sh
   ```

### 🖥️ XFCE Panel Setup (One-Time Step)
1. **Right-click** the top panel > **Panel** > **Add New Items...**
2. Search for and add **Generic Monitor**.
3. **Right-click** the new panel item > **Properties**:
   * **Command:** `/usr/local/bin/fw-indicador`
   * **Label:** Unchecked
   * **Period (s):** `2.00`

### 💻 CLI Usage (Optional)
You can also switch modes directly from any terminal:
```bash
sudo modo-fw seguro
sudo modo-fw hibrido
sudo modo-fw teste
sudo modo-fw status
```

### 🗑️ Uninstallation
To cleanly remove all scripts, symlinks, and `sudoers` rules:
```bash
sudo ./uninstall.sh
```
