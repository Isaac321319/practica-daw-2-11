#!/bin/bash
set -ex
source .env

# Comprobar variables necesarias
: "${WORDPRESS_DB_NAME:?Falta WORDPRESS_DB_NAME}"
: "${WORDPRESS_DB_USER:?Falta WORDPRESS_DB_USER}"
: "${WORDPRESS_DB_PASSWORD:?Falta WORDPRESS_DB_PASSWORD}"
: "${WORDPRESS_DB_HOST:?Falta WORDPRESS_DB_HOST}"
: "${IP_CLIENTE_MYSQL:?Falta IP_CLIENTE_MYSQL}"

# Directorio de instalación
WORDPRESS_DIR="/var/www/html"

echo "=== Descargando WordPress ==="

curl -fsSL https://wordpress.org/latest.tar.gz \
    -o /tmp/latest.tar.gz

echo "=== Descomprimiendo WordPress ==="

tar -xzf /tmp/latest.tar.gz -C /tmp

echo "=== Copiando WordPress a /var/www/html ==="

mkdir -p "$WORDPRESS_DIR"
cp -a /tmp/wordpress/. "$WORDPRESS_DIR/"

echo "=== Creando base de datos ==="

mysql -u root <<EOF
CREATE DATABASE IF NOT EXISTS $WORDPRESS_DB_NAME
CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
EOF

echo "=== Creando usuario MySQL ==="

mysql -u root <<EOF
CREATE USER IF NOT EXISTS '$WORDPRESS_DB_USER'@'$IP_CLIENTE_MYSQL'
IDENTIFIED BY '$WORDPRESS_DB_PASSWORD';

GRANT ALL PRIVILEGES ON $WORDPRESS_DB_NAME.*
TO '$WORDPRESS_DB_USER'@'$IP_CLIENTE_MYSQL';

FLUSH PRIVILEGES;
EOF

echo "=== Configurando wp-config.php ==="

# Crear wp-config.php solamente si todavía no existe
if [ ! -f "$WORDPRESS_DIR/wp-config.php" ]; then

    cp "$WORDPRESS_DIR/wp-config-sample.php" \
       "$WORDPRESS_DIR/wp-config.php"

    # Escapar caracteres especiales para sed
    escape_sed() {
        printf '%s' "$1" | sed 's/[\\&|]/\\&/g'
    }

    DB_NAME_ESCAPED=$(escape_sed "$WORDPRESS_DB_NAME")
    DB_USER_ESCAPED=$(escape_sed "$WORDPRESS_DB_USER")
    DB_PASSWORD_ESCAPED=$(escape_sed "$WORDPRESS_DB_PASSWORD")
    DB_HOST_ESCAPED=$(escape_sed "$WORDPRESS_DB_HOST")

    # Sustituir los datos de conexión
    sed -i "s|database_name_here|$DB_NAME_ESCAPED|" \
        "$WORDPRESS_DIR/wp-config.php"

    sed -i "s|username_here|$DB_USER_ESCAPED|" \
        "$WORDPRESS_DIR/wp-config.php"

    sed -i "s|password_here|$DB_PASSWORD_ESCAPED|" \
        "$WORDPRESS_DIR/wp-config.php"

    sed -i "s|localhost|$DB_HOST_ESCAPED|" \
        "$WORDPRESS_DIR/wp-config.php"

    echo "=== Generando nuevas security keys ==="

    # Eliminar las claves de ejemplo
    sed -i '/AUTH_KEY/d' "$WORDPRESS_DIR/wp-config.php"
    sed -i '/SECURE_AUTH_KEY/d' "$WORDPRESS_DIR/wp-config.php"
    sed -i '/LOGGED_IN_KEY/d' "$WORDPRESS_DIR/wp-config.php"
    sed -i '/NONCE_KEY/d' "$WORDPRESS_DIR/wp-config.php"
    sed -i '/AUTH_SALT/d' "$WORDPRESS_DIR/wp-config.php"
    sed -i '/SECURE_AUTH_SALT/d' "$WORDPRESS_DIR/wp-config.php"
    sed -i '/LOGGED_IN_SALT/d' "$WORDPRESS_DIR/wp-config.php"
    sed -i '/NONCE_SALT/d' "$WORDPRESS_DIR/wp-config.php"

    # Descargar claves de seguridad de WordPress
    SECURITY_KEYS=$(curl -fsSL \
        https://api.wordpress.org/secret-key/1.1/salt/)

    # Convertir salt en una sola línea y sustituir /
    SECURITY_KEYS=$(echo "$SECURITY_KEYS" | tr '\n' ' ' | tr / _)

    # Insertar las nuevas claves
    sed -i "/@-/a $SECURITY_KEYS" "$WORDPRESS_DIR/wp-config.php"

else
    echo "wp-config.php ya existe. Se conserva la configuración actual."
fi

echo "=== Configurando propietario y permisos ==="

chown -R www-data:www-data "$WORDPRESS_DIR"

find "$WORDPRESS_DIR" -type d -exec chmod 755 {} \;
find "$WORDPRESS_DIR" -type f -exec chmod 644 {} \;

chmod 640 "$WORDPRESS_DIR/wp-config.php"

echo "=== Reiniciando Apache ==="

systemctl restart apache2

echo "=== Instalación de WordPress completada ==="

