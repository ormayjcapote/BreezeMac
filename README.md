<div align="center">

<img src="docs/app-icon.png" alt="BreezeMac Apple-style App Icon" width="128" />

# BreezeMac

**100% Free & Open-Source Fan Control & Temperature Monitor for macOS (Intel + Apple Silicon)**  
**Aplicación nativa, 100 % gratuita y de código abierto para controlar ventiladores y sensores SMC en Mac**

[![Download Latest DMG](https://img.shields.io/badge/Download-BreezeMac%20v1.1.1%20Universal-1479f2?style=for-the-badge&logo=apple&logoColor=white)](https://github.com/ormayjcapote/BreezeMac/releases/latest/download/BreezeMac-1.1.1-Universal.dmg)
[![Website](https://img.shields.io/badge/Website-GitHub%20Pages-00c4d6?style=for-the-badge&logo=githubpages&logoColor=white)](https://ormayjcapote.github.io/BreezeMac/)
[![All Apps](https://img.shields.io/badge/All%20Apps-Portal-18a0fb?style=for-the-badge)](https://ormayjcapote.github.io/)
[![License: MIT](https://img.shields.io/badge/License-MIT-2ee59d?style=for-the-badge)](LICENSE)
[![Donate via PayPal](https://img.shields.io/badge/Donate-PayPal-0070ba?style=for-the-badge&logo=paypal&logoColor=white)](https://www.paypal.com/donate/?business=ormayjcapote%40gmail.com&no_recurring=0&item_name=BreezeMac+-+Control+gratuito+de+ventiladores+para+Mac&currency_code=USD)

![macOS 13+](https://img.shields.io/badge/macOS-13.0%2B%20Ventura%20%2F%20Sonoma%20%2F%20Sequoia-black?logo=apple)
![Architecture](https://img.shields.io/badge/Arch-Universal%20(Intel%20x86__64%20%2B%20Apple%20Silicon%20arm64)-blue)
![Languages](https://img.shields.io/badge/Languages-English%20%2F%20Espa%C3%B1ol-purple)
![Themes](https://img.shields.io/badge/Themes-Light%20%2F%20Dark%20%2F%20System-informational)

</div>

---

## Screenshots / Capturas de Pantalla

| Dark Mode (Español) | Light Mode (English) |
| :---: | :---: |
| <img src="docs/screenshots/dashboard-dark-es.png" alt="BreezeMac Dark Mode Español" width="440" /> | <img src="docs/screenshots/dashboard-light-en.png" alt="BreezeMac Light Mode English" width="440" /> |

| Custom Sensor Thermal Curve / Curva Térmica | Live Menu Bar Popover / Barra de Menú |
| :---: | :---: |
| <img src="docs/screenshots/fan-curve-dark.png" alt="BreezeMac Thermal Curve" width="440" /> | <img src="docs/screenshots/menubar-popover.png" alt="BreezeMac Menu Bar Popover" width="280" /> |

---

## English Overview

**BreezeMac** is a lightweight, native SwiftUI + C (`IOKit / AppleSMC`) macOS utility that lets you monitor live thermal sensors and control fan speeds on **Intel** and **Apple Silicon** Macs with physical fans — with **zero paywalls, zero subscriptions, and zero telemetry**.

### Key Features
- **Bilingual UI (English & Español)** + **Light / Dark / System Theme**: Instant 1-click switching from the toolbar, menu bar, or Settings.
- **Direct Hardware `AppleSMC` Reading**: Automatically detects all physical fans (`current`, `min`, `max`, `target` RPM) and thermal sensors (CPU, GPU, battery, SSD, RAM, palm rest, chassis).
- **3 Per-Fan Control Modes**:
  - **Automatic**: Native Apple SMC control.
  - **Constant RPM (Manual)**: Precise slider + quick presets, always safely clamped within hardware `[F{i}Mn, F{i}Mx]`.
  - **Sensor-Based Thermal Curve**: Pick any sensor + start/max temperature with smooth live curve preview and hysteresis.
- **One-Click Quick Presets**: *Automatic*, *Silent*, *Balanced*, *Performance*, and *Full Blast*.
- **Live Menu Bar Monitor**: Shows live RPM and temperature in the macOS menu bar with a quick-switch popover.
- **Thermal Overheat Protection**: Automatically ramps fans to 100% if any sensor exceeds your safety threshold (default `96 °C`).
- **Optional Passwordless Helper (`breezemac-helper`)**: One-click install to `/usr/local/libexec/breezemac-helper` for smooth background curves without repeated password prompts (and one-click uninstall).

### Quick Install
1. Download **[BreezeMac-1.1.1-Universal.dmg](https://github.com/ormayjcapote/BreezeMac/releases/latest/download/BreezeMac-1.1.1-Universal.dmg)**.
2. Drag **`BreezeMac.app`** into **`Applications`**.
3. On first launch (ad-hoc signed indie app), **Right-click → Open** on `BreezeMac.app`.

---

## Descripción en Español

**BreezeMac** es una aplicación nativa de macOS (SwiftUI + IOKit/AppleSMC), **100 % gratuita y de código abierto (MIT)**, para monitorear temperaturas y controlar la velocidad de los ventiladores en Mac con procesador **Intel** y **Apple Silicon** (con ventiladores físicos).

### Características principales
- **Interfaz Bilingüe (Español e Inglés)** + **Tema Claro / Oscuro / Sistema**: Cambio instantáneo con un clic desde la barra superior, la barra de menú o Ajustes.
- **Lectura directa por hardware (`AppleSMC`)**: Detecta automáticamente todos los ventiladores del Mac, sus RPM actuales, mínimas, máximas y objetivo, además de los sensores térmicos disponibles (CPU, GPU, batería, SSD, chasis).
- **3 modos de control por ventilador**: *Automático*, *RPM Fija (Manual)* y *Curva por Sensor* con vista previa gráfica e histéresis.
- **Perfiles rápidos con un clic**: *Automático*, *Silencioso*, *Equilibrado*, *Alto Rendimiento* y *Turbo Máximo*.
- **Barra de menú en vivo** + **Protección térmica automática** (activa ventiladores al 100 % si se supera la temperatura crítica).
- **Ayudante SMC seguro (`breezemac-helper`)**: Instalable y desinstalable con un clic desde Ajustes para que las curvas funcionen sin pedir contraseña repetidamente.

### Instalación rápida
1. Descarga **[BreezeMac-1.1.1-Universal.dmg](https://github.com/ormayjcapote/BreezeMac/releases/latest/download/BreezeMac-1.1.1-Universal.dmg)**.
2. Arrastra **`BreezeMac.app`** a la carpeta **`Applications`**.
3. La primera vez, haz **clic derecho → Abrir** sobre `BreezeMac.app`.

### Compilar desde el código fuente
Requiere macOS 13.0+ y Xcode Command Line Tools (`swift` 5.8+):
```bash
chmod +x build_app.sh build_dmg.sh
./build_app.sh
./build_dmg.sh
```

---

## Support / Apoyar el proyecto (PayPal)

BreezeMac is 100% free and open source. If it keeps your Mac cooler and quieter, consider supporting development via PayPal:

- **PayPal**: `ormayjcapote@gmail.com`
- **[Donate with PayPal / Donar con PayPal](https://www.paypal.com/donate/?business=ormayjcapote%40gmail.com&no_recurring=0&item_name=BreezeMac+-+Control+gratuito+de+ventiladores+para+Mac&currency_code=USD)**
