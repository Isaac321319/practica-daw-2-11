#!/bin/bash
set -ex
cd "$(dirname "$0")"
set +x  # Ocultar las contraseñas
source .env
: "${WORDPRESS_DB_NAME:?}" "${WORDPRESS_DB_USER:?}" "${WORDPRESS_DB_PASSWORD:?}"
: "${WORDPRESS_DB_HOST:?}" "${IP_CLIENTE_MYSQL:?}" "${IP_ADMIN:?}"
: "${SERVER_NAME:?}"
set -x

ROOT_DIR=/var/www/html
WORDPRESS_DIR="$ROOT_DIR/wordpress"
TEMP=$(mktemp -d /tmp/wordpress.XXXXXXXX)
trap 'rm -rf "$TEMP"' EXIT
test -r ../htaccess/.htaccess
test -r ../htaccess/wp-admin.htaccess

# Descargar WordPress solo en la primera instalación
if [ ! -f "$WORDPRESS_DIR/wp-settings.php" ]; then
    curl -fsSL https://wordpress.org/latest.tar.gz -o "$TEMP/latest.tar.gz"
    tar -xzf "$TEMP/latest.tar.gz" -C "$TEMP"
    mkdir -p "$WORDPRESS_DIR"
    cp -an "$TEMP/wordpress/." "$WORDPRESS_DIR/"
fi

# Crear la base de datos y el usuario sin borrar los datos
set +x
mysql -u root <<SQL
CREATE DATABASE IF NOT EXISTS \`$WORDPRESS_DB_NAME\`
    CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS '$WORDPRESS_DB_USER'@'$IP_CLIENTE_MYSQL'
    IDENTIFIED BY '$WORDPRESS_DB_PASSWORD';
GRANT ALL PRIVILEGES ON \`$WORDPRESS_DB_NAME\`.*
    TO '$WORDPRESS_DB_USER'@'$IP_CLIENTE_MYSQL';
SQL

# Crear wp-config.php solo si todavía no existe
if [ ! -f "$WORDPRESS_DIR/wp-config.php" ]; then
    CONFIG="$TEMP/wp-config.php"
    cp "$WORDPRESS_DIR/wp-config-sample.php" "$CONFIG"
    sed -i -f - "$CONFIG" <<SED
s|database_name_here|$WORDPRESS_DB_NAME|
s|username_here|$WORDPRESS_DB_USER|
s|password_here|$WORDPRESS_DB_PASSWORD|
/DB_HOST/s|localhost|$WORDPRESS_DB_HOST|
SED

    # Sustituir las claves de ejemplo por las de WordPress
    curl -fsSL https://api.wordpress.org/secret-key/1.1/salt/ -o "$TEMP/keys"
    test -s "$TEMP/keys"
    sed -i '/^define.*_KEY\|^define.*_SALT/d' "$CONFIG"
    sed -i "/@-/r $TEMP/keys" "$CONFIG"

    # La web se visita desde la raíz aunque WordPress esté en /wordpress
    sed -i "/DB_COLLATE/a define('WP_SITEURL', 'https://$SERVER_NAME/wordpress');" "$CONFIG"
    sed -i "/WP_SITEURL/a define('WP_HOME', 'https://$SERVER_NAME');" "$CONFIG"

    install -m 640 "$CONFIG" "$WORDPRESS_DIR/wp-config.php"
fi
set -x

# A5. Cargar WordPress desde el index.php de la raíz
if [ ! -f "$ROOT_DIR/index.php" ]; then
    cp "$WORDPRESS_DIR/index.php" "$ROOT_DIR/index.php"
    sed -i "s#wp-blog-header.php#wordpress/wp-blog-header.php#" "$ROOT_DIR/index.php"
fi
# A6. Restringir el acceso a la administración
sed "s/IP_ADMIN_HERE/$IP_ADMIN/g" ../htaccess/.htaccess > "$ROOT_DIR/.htaccess"
sed "s/IP_ADMIN_HERE/$IP_ADMIN/g" ../htaccess/wp-admin.htaccess \
    > "$WORDPRESS_DIR/wp-admin/.htaccess"

# Propietario y permisos
chown -R www-data:www-data "$ROOT_DIR"
find "$ROOT_DIR" -type d -exec chmod 755 {} +
find "$ROOT_DIR" -type f ! -name wp-config.php -exec chmod 644 {} +
chmod 640 "$WORDPRESS_DIR/wp-config.php"

apache2ctl configtest
systemctl restart apache2
echo "WordPress instalado en $WORDPRESS_DIR"
