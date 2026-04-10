<?php

$host = "mysql-1b429707-xrda3-society.i.aivencloud.com";
$username = "avnadmin";
$password = "AVNS_3WsNJ51B4j1lINy6N9_";
$database = "defaultdb";
$port = 25137; // ⚠️ IMPORTANT (get from Aiven dashboard)

// Initialize connection
$conn = mysqli_init();

// Set SSL
mysqli_ssl_set($conn, NULL, NULL, __DIR__ . "/ca.pem", NULL, NULL);

// Connect using SSL
mysqli_real_connect(
    $conn,
    $host,
    $username,
    $password,
    $database,
    $port,
    NULL,
    MYSQLI_CLIENT_SSL
);

// Check connection
if (!$conn) {
    die("Connection failed: " . mysqli_connect_error());
}

echo "Connected successfully";

?>