<?php
$host = "mysql-1b429707-xrda3-society.i.aivencloud.com";
$username = "avnadmin";
$password = "AVNS_3WsNJ51B4j1lINy6N9_";
$database = "defaultdb"; 
$port = 25137; 

$conn = mysqli_init();

// We use realpath to make sure Render's server can find the 'ca.pem' file
$ssl_cert = realpath(__DIR__ . "/ca.pem");

mysqli_ssl_set($conn, NULL, NULL, $ssl_cert, NULL, NULL);

// This tells the server not to get stuck checking the certificate
mysqli_options($conn, MYSQLI_OPT_SSL_VERIFY_SERVER_CERT, false);

$success = mysqli_real_connect(
    $conn,
    $host,
    $username,
    $password,
    $database,
    $port,
    NULL,
    MYSQLI_CLIENT_SSL
);

if (!$success) {
    // We log the error instead of 'dying' to prevent the header error
    error_log("Connection failed: " . mysqli_connect_error());
}
?>