<?php
// Database Configuration
$db_host = 'mysql-1b429707-xrda3-society.i.aivencloud.com';
$db_user = 'avnadmin';
$db_pass = 'AVNS_3WsNJ51B4j1lINy6N9_';
$db_name = 'defaultdb';
$port = 25137;

$conn = new mysqli($db_host, $db_user, $db_pass, $db_name);
if ($conn->connect_error) {
    http_response_code(500);
    echo json_encode(['success' => false, 'message' => 'Database connection failed']);
    exit;
}
$conn->set_charset('utf8mb4');
