# BreezeMac — Control Gratuito de Ventiladores para macOS

**BreezeMac** es una aplicación nativa de macOS (SwiftUI + IOKit/AppleSMC), **100% gratuita y de código abierto (MIT)**, para monitorear temperaturas y controlar la velocidad de los ventiladores en Mac con procesador **Intel** y **Apple Silicon** (con ventiladores físicos).

## Características principales

- **Lectura directa por hardware (`AppleSMC`)**: Detecta automáticamente todos los ventiladores del Mac, sus RPM actuales, mínimas, máximas y objetivo, además de los sensores térmicos disponibles (CPU, GPU, batería, SSD, chasis).
- **3 modos de control por ventilador**:
  - **Automático**: Control nativo del SMC de Apple.
  - **RPM Fija (Manual)**: Control preciso con deslizador y accesos rápidos, siempre acotado al rango seguro `[Mín, Máx]` del hardware.
  - **Curva por Sensor**: Ajusta suavemente la velocidad en función de cualquier sensor térmico (con vista previa gráfica e histéresis para evitar cambios bruscos).
- **Perfiles rápidos con un clic**: *Automático*, *Silencioso*, *Equilibrado*, *Alto Rendimiento* y *Turbo Máximo*.
- **Barra de menú en vivo**: Muestra RPM y temperatura directamente en la barra superior con popover interactivo.
- **Protección térmica automática**: Si cualquier sensor supera la temperatura crítica configurada (por defecto 96 °C), activa los ventiladores al máximo automáticamente.
- **Ayudante SMC seguro (`breezemac-helper`)**: Permite instalar permisos de escritura SMC en `/usr/local/libexec/breezemac-helper` con un solo clic (y desinstalarlo con un clic) para que las curvas térmicas funcionen sin pedir contraseña repetidamente.

## Cómo abrir e instalar

1. Ejecuta la aplicación directamente desde:
   ```bash
   open dist/BreezeMac.app
   ```
2. (Opcional) Cópiala a tu carpeta de Aplicaciones:
   ```bash
   cp -R dist/BreezeMac.app /Applications/
   ```

## Cómo recompilar desde el código fuente

Requiere macOS 13.0+ y Xcode Command Line Tools (`swift` 5.8+):

```bash
chmod +x build_app.sh
./build_app.sh
```

## Uso desde terminal (`breezemac-helper`)

También incluye la herramienta de línea de comandos:

```bash
# Ver estado de ventiladores y sensores en JSON
./dist/BreezeMac.app/Contents/Resources/breezemac-helper status

# Fijar ventilador 0 a 3500 RPM (requiere sudo)
sudo ./dist/BreezeMac.app/Contents/Resources/breezemac-helper set 0 3500

# Devolver todos los ventiladores a modo automático
sudo ./dist/BreezeMac.app/Contents/Resources/breezemac-helper auto-all
```

## Seguridad

- `breezemac-helper` **no ejecuta comandos arbitrarios de shell** y siempre limita cualquier valor de RPM dentro del rango físico `[F{i}Mn, F{i}Mx]` reportado por el hardware de Apple.
- Al salir de la aplicación (si el ayudante está instalado), BreezeMac devuelve automáticamente los ventiladores al control nativo de macOS.

## Apoyar el proyecto (Donaciones)

BreezeMac es 100 % gratuito y de código abierto. Si deseas apoyar su desarrollo, puedes hacer una donación voluntaria vía PayPal a la cuenta:

- **PayPal**: `ormayjcapote@gmail.com`
- **Enlace directo**: https://www.paypal.com/donate/?business=ormayjcapote%40gmail.com&no_recurring=0&item_name=BreezeMac+-+Control+gratuito+de+ventiladores+para+Mac&currency_code=USD
