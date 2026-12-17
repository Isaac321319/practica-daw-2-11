# Despliegue automatizado de WordPress

## - A2: Script de instalacion lamp

El script consiste de varias cosas:

![Script de instalar lamp](/img/install_lamp.png)

Primero actualiza los repositorios.

Despues instala Apache, varias cosas de PHP y por ultimo MySQL Server

al terminar, copia los contenidos del archivo de configuracion por defecto de apache y los lleva a la carpeta /conf/

despues habilita e modulo de Rewrite y elimina la paggina por defecto de apache

habilita los servicios de apache2 y mysql y despues los reinicia para su correcto funcionamiento.

## - A3: Script de setUp de https, Certicado autofirmado

![Script de certificado https](/img/setup_http.png)

## - A4: Instalacion y despliegue de WordPress en root

![Script de deploy wordpress en root](/img/deploy_wordpress_root_directory_1.png)

Descarga e instala WordPress en el directorio raíz de Apache (/var/www/html). Crea la base de datos y el usuario de MySQL, configura wp-config.php, genera las claves de seguridad y aplica las restricciones de acceso mediante .htaccess. Finalmente, establece los permisos y reinicia Apache.

## - A5: Instalacion y despliegue de WordPress en var/www/html/wordpress

![Script de deploy wordpress en directorio propio](/img/deploy_wordpress_own_root.png)

Realiza las mismas operaciones que el script anterior, pero instala WordPress en /var/www/html/wordpress. Además, configura WP_SITEURL y WP_HOME, copia y modifica el archivo index.php en el directorio raíz para permitir el acceso al sitio mediante la IP elástica sin añadir /wordpress a la URL.
## - A6. Seguridad mínima con .htaccess

Se han configurado los archivos .htaccess para proteger wp-config.php
y restringir el acceso a la administración a la IP autorizada.


![Protección de wp-config.php](img/403-forbidden.png)



![Acceso restringido](img/forbidden-nav.png)

## - A7. Instalación y contenido de WordPress

Se han configurado los enlaces permanentes, creado dos entradas
con una imagen destacada y un enlace interno, y activado un plugin.

![Entrada con enlace permanente](img/wordpress_install.png)



--- 

## - B1 backup_wordpress.sh

