FROM php:8.2-apache

# Enable Apache modules
RUN a2enmod rewrite

# Install required PHP extensions
RUN docker-php-ext-install mysqli pdo pdo_mysql

# Set working directory
WORKDIR /var/www/html/

# Copy all project files
COPY . /var/www/html/

# Set proper permissions
RUN chown -R www-data:www-data /var/www/html \
    && chmod -R 755 /var/www/html

# Allow .htaccess override (for routing)
RUN sed -i 's/AllowOverride None/AllowOverride All/g' /etc/apache2/apache2.conf

# Set default index file priority
RUN echo "DirectoryIndex index.php index.html" >> /etc/apache2/apache2.conf

# Expose port (Render uses this internally)
EXPOSE 80

# Start Apache (default command, but explicitly added for clarity)
CMD ["apache2-foreground"]