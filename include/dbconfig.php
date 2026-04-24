<?php
// Prepending p: to the host enables persistent connections, which 
// significantly reduces the time spent on SSL handshakes per page load.
$host = "p:mysql-1b429707-xrda3-society.i.aivencloud.com";
$username = "avnadmin";
$password = "AVNS_3WsNJ51B4j1lINy6N9_";
$database = "defaultdb"; 
$port = 25137; 

$conn = mysqli_init();

// Set a connection timeout (in seconds) to prevent long hangs
mysqli_options($conn, MYSQLI_OPT_CONNECT_TIMEOUT, 5);

// We use realpath to make sure the server can find the 'ca.pem' file
$ssl_cert = realpath(__DIR__ . "/ca.pem");

mysqli_ssl_set($conn, NULL, NULL, $ssl_cert, NULL, NULL);

// This tells the server not to get stuck checking the certificate
mysqli_options($conn, MYSQLI_OPT_SSL_VERIFY_SERVER_CERT, false);

$success = mysqli_real_connect(
    $conn,
    $host,
    $username,
    $password,
    $database, // FIXED: Changed $data to $database
    $port,
    NULL,
    MYSQLI_CLIENT_SSL
);              

if (!$success) {
    // Log the error and provide a user-friendly message
    error_log("Connection failed: " . mysqli_connect_error());
    die("Database connection failed."); 
} else {
    // Ensure the connection uses the correct charset for faster data handling
    mysqli_set_charset($conn, "utf8mb4");
}

// --- ADDED PER TECH LEAD REQUEST ---
// This is the URL used for redirects in your project
$base_url = "https://xrda3_society-backend.onrender.com/"; 
?>