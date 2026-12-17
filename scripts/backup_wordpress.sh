#!/bin/bash

set -ex
set +x
source .env
set -x

umask 077

# Detectar el modo de instalación
if [ -f /var/www/html/wordpress/wp-config.php ]; then
    WP_PATH=/var/www/html/wordpress
    MODO=directorio
elif [ -f /var/www/html/wp-config.php ]; then
    WP_PATH=/var/www/html
    MODO=raiz
else
    echo "No se encuentra WordPress"
    exit 1
fi

FECHA=$(date +%Y%m%d-%H%M%S)
NOMBRE="wordpress-$SERVER_NAME-$FECHA.tar.gz"
PAQUETE="/tmp/$NOMBRE"
TEMP=$(mktemp -d)

trap 'rm -rf "$TEMP"' EXIT

# Exportar la base de datos
mysqldump -u root --single-transaction \
    --no-tablespaces "$WORDPRESS_DB_NAME" \
    > "$TEMP/wordpress.sql"

# Comprimir wp-content
tar -czf "$TEMP/wp-content.tar.gz" \
    -C "$WP_PATH" wp-content

# Guardar los datos del origen
echo "ORIGEN_SERVER=$SERVER_NAME" > "$TEMP/origen.env"
echo "ORIGEN_MODO=$MODO" >> "$TEMP/origen.env"

# Crear el paquete final
tar -czf "$PAQUETE" -C "$TEMP" \
    wordpress.sql wp-content.tar.gz origen.env

# Generar el checksum
cd /tmp
sha256sum "$NOMBRE" > "$NOMBRE.sha256"

# Establecer propietario y permisos
chown "${SUDO_USER:-$(whoami)}" "$PAQUETE" "$PAQUETE.sha256"
chmod 600 "$PAQUETE" "$PAQUETE.sha256"

echo "Copia de seguridad realizada correctamente"
echo "$PAQUETE"
