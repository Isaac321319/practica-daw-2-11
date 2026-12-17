#!/bin/bash
set -ex
set +x
source .env
set -x

# Rutas de los certificados
CERT_KEY="/etc/ssl/private/wordpress.key"
CERT_FILE="/etc/ssl/certs/wordpress.crt"

# Comprobar si ya existe un certificado válido para nuestra IP
if [ -f "$CERT_KEY" ] && [ -f "$CERT_FILE" ] && \
   openssl x509 -in "$CERT_FILE" -noout -checkip "$SERVER_NAME" >/dev/null 2>&1; then
    echo "Ya existe un certificado para $SERVER_NAME. No se genera otro."
else
    echo "Generando certificado autofirmado para $SERVER_NAME"

    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout "$CERT_KEY" \
        -out "$CERT_FILE" \
        -subj "/C=ES/O=$CERT_ORGANIZATION/CN=$SERVER_NAME" \
        -addext "subjectAltName=IP:$SERVER_NAME"
fi

# Proteger la clave privada
chmod 600 "$CERT_KEY"

# Copiar configuración HTTPS de Apache
cp ../conf/default-ssl.conf \
   /etc/apache2/sites-available/default-ssl.conf

# Sustituir ServerName por la IP de nuestra instancia
sed -i "s|PUT_YOUR_SERVER_NAME_HERE|$SERVER_NAME|g" \
    /etc/apache2/sites-available/default-ssl.conf

# Activar redirección HTTP a HTTPS
sed -i -E \
    "s|^[[:space:]]*#?[[:space:]]*Redirect permanent /.*|    Redirect permanent / https://$SERVER_NAME/|" \
    /etc/apache2/sites-available/000-default.conf

# Activar módulo SSL
a2enmod ssl

# Activar sitio HTTPS
a2ensite default-ssl

# Comprobar configuración de Apache
apache2ctl configtest

# Recargar Apache
systemctl reload apache2

echo "Configuración HTTPS completada correctamente"
