<?php
$host = "mysql-1b429707-xrda3-society.i.aivencloud.com";
$username = "avnadmin";
$password = "AVNS_3WsNJ51B4j1lINy6N9_";
$database = "defaultdb"; 
$port = 25137; 

$conn = mysqli_init();

// Make sure ca.pem is in the same folder as this file
mysqli_ssl_set($conn, NULL, NULL, __DIR__ . "/ca.pem", NULL, NULL);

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
    die("Connection failed: " . mysqli_connect_error());
}
?>