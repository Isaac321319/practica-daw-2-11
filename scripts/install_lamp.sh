#!/bin/bash
set -ex
source .env

# Actualizar repositorios
apt update

# Instalar Apache, PHP y MySQL Server
apt install -y \
    apache2 \
    php \
    php-mysql \
    php-xml \
    php-mbstring \
    php-curl \
    php-zip \
    php-gd \
    php-intl \
    mysql-server

# Copiar configuración de Apache
cp ../conf/000-default.conf /etc/apache2/sites-available/000-default.conf

# Activar mod_rewrite
a2enmod rewrite

# Eliminar página por defecto de Apache
rm -f /var/www/html/index.html

# Habilitar servicios
systemctl enable apache2
systemctl enable mysql

# Reiniciar servicios
systemctl restart apache2
systemctl restart mysql

echo "Instalación LAMP completada correctamente"
