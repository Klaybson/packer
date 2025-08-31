# #!/bin/bash


# DEBIAN_FRONTEND=noninteractive

# ## set timezone
# sudo timedatectl set-timezone America/Bahia


# ## Disable firewalld (Ubuntu usa ufw por padrão)
# sudo systemctl stop ufw
# sudo systemctl disable ufw
# # ufw app list
# # ufw status


# ## Habilita repositórios necessários e atualiza
# sudo apt update && sudo apt upgrade
# sudo apt install software-properties-common curl wget lsb-release gnupg


# ## Adiciona repositório PHP 8.2 (Ubuntu 24.04 pode já ter)
# sudo add-apt-repository ppa:ondrej/php
# sudo apt update


# ## Instala apache, php e módulos necessários
# sudo apt install apache2 php8.2 php8.2-cli php8.2-common php8.2-mysql php8.2-soap php8.2-intl php8.2-bcmath php8.2-curl php8.2-gd php8.2-mbstring php8.2-xml php8.2-zip php-pear libapache2-mod-php8.2 git openjdk-8-jdk php8.2-dev
#Instalacao apache
sudo apt install -y apache2

# 1. Ocultar versão do Apache
sudo sed -i '$a ServerTokens Prod\nServerSignature Off' /etc/apache2/apache2.conf

# 2. Desabilitar listagem de diretórios nos principais blocos <Directory>
sudo sed -i -e '/<Directory \/>/,/<\/Directory>/ s/Options .*/Options -Indexes +FollowSymLinks/' \
       -e '/<Directory \/usr\/share>/,/<\/Directory>/ s/Options .*/Options -Indexes +FollowSymLinks/' \
       -e '/<Directory \/var\/www\/>/,/<\/Directory>/ s/Options .*/Options -Indexes +FollowSymLinks/' \
       /etc/apache2/apache2.conf

# 3. Desabilitar método TRACE
sudo sed -i '$a TraceEnable Off' /etc/apache2/apache2.conf

# 4. Ativar módulo headers
sudo a2enmod headers

# 5. Adicionar cabeçalhos de segurança no VirtualHost HTTP
sudo sed -i '/<VirtualHost \*:80>/a \
    Header always set X-Content-Type-Options "nosniff"\n\
    Header always set X-Frame-Options "DENY"\n\
    Header always set X-XSS-Protection "1; mode=block"\n\
    Header always set Referrer-Policy "no-referrer"\n\
    Header always set Strict-Transport-Security "max-age=31536000; includeSubDomains; preload"' \
    /etc/apache2/sites-available/000-default.conf

# 6. Adicionar cabeçalhos de segurança no VirtualHost HTTPS + redirecionamento para /sei
sudo sed -i '/<VirtualHost \*:443>/a \
    RedirectMatch ^/$ /sei\n\
    Header always set X-Content-Type-Options "nosniff"\n\
    Header always set X-Frame-Options "DENY"\n\
    Header always set X-XSS-Protection "1; mode=block"\n\
    Header always set Referrer-Policy "no-referrer"\n\
    Header always set Strict-Transport-Security "max-age=31536000; includeSubDomains; preload"' \
    /etc/apache2/sites-available/default-ssl.conf

# 7. Testar configuração e reiniciar o Apache
sudo apachectl configtest && sudo systemctl restart apache2
