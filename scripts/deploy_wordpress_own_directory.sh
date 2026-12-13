
#!/bin/bash
set -ex
source .env

# Comprobar variables necesarias
: "${WORDPRESS_DB_NAME:?Falta WORDPRESS_DB_NAME}"
: "${WORDPRESS_DB_USER:?Falta WORDPRESS_DB_USER}"
: "${WORDPRESS_DB_PASSWORD:?Falta WORDPRESS_DB_PASSWORD}"
: "${WORDPRESS_DB_HOST:?Falta WORDPRESS_DB_HOST}"
: "${IP_CLIENTE_MYSQL:?Falta IP_CLIENTE_MYSQL}"
: "${SERVER_NAME:?Falta SERVER_NAME}"

# Directorios
WORDPRESS_DIR="/var/www/html/wordpress"
ROOT_DIR="/var/www/html"

echo "=== Descargando WordPress ==="

curl -fsSL https://wordpress.org/latest.tar.gz \
    -o /tmp/latest.tar.gz

echo "=== Descomprimiendo WordPress ==="

tar -xzf /tmp/latest.tar.gz -C /tmp

echo "=== Copiando WordPress a /var/www/html/wordpress ==="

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

# Crear configuración solamente si no existe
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

    # Configurar base de datos
    sed -i "s|database_name_here|$DB_NAME_ESCAPED|" \
        "$WORDPRESS_DIR/wp-config.php"

    sed -i "s|username_here|$DB_USER_ESCAPED|" \
        "$WORDPRESS_DIR/wp-config.php"

    sed -i "s|password_here|$DB_PASSWORD_ESCAPED|" \
        "$WORDPRESS_DIR/wp-config.php"

    sed -i "s|localhost|$DB_HOST_ESCAPED|" \
        "$WORDPRESS_DIR/wp-config.php"

    # Eliminar claves de ejemplo
    sed -i '/AUTH_KEY/d' "$WORDPRESS_DIR/wp-config.php"
    sed -i '/SECURE_AUTH_KEY/d' "$WORDPRESS_DIR/wp-config.php"
    sed -i '/LOGGED_IN_KEY/d' "$WORDPRESS_DIR/wp-config.php"
    sed -i '/NONCE_KEY/d' "$WORDPRESS_DIR/wp-config.php"
    sed -i '/AUTH_SALT/d' "$WORDPRESS_DIR/wp-config.php"
    sed -i '/SECURE_AUTH_SALT/d' "$WORDPRESS_DIR/wp-config.php"
    sed -i '/LOGGED_IN_SALT/d' "$WORDPRESS_DIR/wp-config.php"
    sed -i '/NONCE_SALT/d' "$WORDPRESS_DIR/wp-config.php"

    # Generar nuevas security keys
    SECURITY_KEYS=$(curl -fsSL \
        https://api.wordpress.org/secret-key/1.1/salt/)

    SECURITY_KEYS=$(echo "$SECURITY_KEYS" | tr '\n' ' ' | tr / _)

    sed -i "/@-/a $SECURITY_KEYS" "$WORDPRESS_DIR/wp-config.php"

    echo "=== Configurando URL de WordPress ==="

    # Definir URL de WordPress y URL pública
    sed -i "/DB_COLLATE/a define('WP_SITEURL', 'https://$SERVER_NAME/wordpress');" \
        "$WORDPRESS_DIR/wp-config.php"

    sed -i "/WP_SITEURL/a define('WP_HOME', 'https://$SERVER_NAME');" \
        "$WORDPRESS_DIR/wp-config.php"

else
    echo "wp-config.php ya existe. Se conserva la configuración actual."
fi

echo "=== Configurando index.php principal ==="

# Copiar index.php al directorio principal si todavía no existe
if [ ! -f "$ROOT_DIR/index.php" ]; then
    cp "$WORDPRESS_DIR/index.php" "$ROOT_DIR/index.php"

    sed -i "s#wp-blog-header.php#wordpress/wp-blog-header.php#" \
        "$ROOT_DIR/index.php"
fi

echo "=== Configurando propietario y permisos ==="

chown -R www-data:www-data "$ROOT_DIR"

find "$ROOT_DIR" -type d -exec chmod 755 {} \;
find "$ROOT_DIR" -type f -exec chmod 644 {} \;

chmod 640 "$WORDPRESS_DIR/wp-config.php"

echo "=== Reiniciando Apache ==="

systemctl restart apache2

echo "=== Instalación de WordPress en subdirectorio completada ==="
