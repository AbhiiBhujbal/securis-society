<?php
$conn = mysqli_init();
mysqli_ssl_set($conn, NULL, NULL, NULL, NULL, NULL);

if (!mysqli_real_connect($conn, "HOST", "USER", "PASS", "DB", PORT)) {
    die("Connection failed: " . mysqli_connect_error());
}

echo "Connected successfully";
?>