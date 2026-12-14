#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

APP_NAME="BreezeMac"
VERSION="1.0.0"
APP_BUNDLE="$SCRIPT_DIR/dist/${APP_NAME}.app"
DMG_STAGING="$SCRIPT_DIR/dist/dmg-staging"
DMG_OUT="$SCRIPT_DIR/dist/${APP_NAME}-${VERSION}-Universal.dmg"
SHA_OUT="${DMG_OUT}.sha256"

if [[ ! -d "$APP_BUNDLE" ]]; then
    echo "==> No existe ${APP_BUNDLE}, compilando primero..."
    "$SCRIPT_DIR/build_app.sh"
fi

echo "==> Preparando contenido del instalador DMG Universal..."
rm -rf "$DMG_STAGING" "$DMG_OUT" "$SHA_OUT"
mkdir -p "$DMG_STAGING"

cp -R "$APP_BUNDLE" "$DMG_STAGING/"
ln -s /Applications "$DMG_STAGING/Applications"

cat > "$DMG_STAGING/LEEME.txt" <<EOF
BreezeMac ${VERSION} (Universal: Intel + Apple Silicon)
Control Gratuito de Ventiladores para macOS 13+
=======================================================

INSTALACION:
1. Arrastra "BreezeMac.app" hacia la carpeta "Applications".
2. Abre BreezeMac desde Aplicaciones (si macOS avisa que es de un
   desarrollador no identificado, haz clic derecho -> Abrir).
3. Opcional: dentro de la app, haz clic en "Instalar ayudante" para
   habilitar las curvas termicas automaticas sin pedir contrasena.

COMPATIBILIDAD:
- Mac Intel (x86_64) y Apple Silicon M1/M2/M3/M4 (arm64) con ventiladores.
- Requiere macOS 13.0 Ventura o superior.

APOYA EL PROYECTO (100% GRATUITO Y OPEN SOURCE):
PayPal: ormayjcapote@gmail.com
https://www.paypal.com/donate/?business=ormayjcapote%40gmail.com&no_recurring=0&item_name=BreezeMac+-+Control+gratuito+de+ventiladores+para+Mac&currency_code=USD

Licencia: MIT
EOF

echo "==> Generando ${DMG_OUT}..."
hdiutil create \
    -volname "${APP_NAME} ${VERSION}" \
    -srcfolder "$DMG_STAGING" \
    -ov \
    -format UDZO \
    -imagekey zlib-level=9 \
    "$DMG_OUT"

rm -rf "$DMG_STAGING"

shasum -a 256 "$DMG_OUT" > "$SHA_OUT"

echo ""
echo "✅ Instalador DMG Universal creado correctamente:"
echo "   $DMG_OUT"
echo "   SHA-256: $(cat "$SHA_OUT")"
