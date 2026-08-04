<?php

require_once __DIR__ . '/../../ApiResponse.php';

class AdminHandler
{
    private $conn;
    private $input;

    public function __construct($conn, $auth, $input)
    {
        $this->conn = $conn;
        $this->input = $input;
    }

    public function handle($method, $action = null, $id = null)
    {
        switch ($action) {

            case 'login':

                if ($method !== 'POST') {
                    ApiResponse::error('Method Not Allowed', 405);
                }

                $this->login();
                break;

            default:
                ApiResponse::notFound('Admin endpoint not found');
        }
    }

    private function login()
    {
        $email = trim($this->input['email'] ?? '');
        $password = trim($this->input['password'] ?? '');

        if (empty($email)) {
            ApiResponse::error('Email is required',400);
        }

        if (empty($password)) {
            ApiResponse::error('Password is required',400);
        }

        $stmt = $this->conn->prepare(
            "SELECT
                a.id,
                a.name,
                a.email,
                a.password_hash,
                a.role,
                a.status,
                a.society_id,
                s.name AS society_name
            FROM tbl_admin a
            LEFT JOIN tbl_society s
                ON s.id = a.society_id
            WHERE a.email = ?
            LIMIT 1"
        );

        if (!$stmt) {
            ApiResponse::error($this->conn->error,500);
        }

        $stmt->bind_param("s", $email);
        $stmt->execute();

        $result = $stmt->get_result();

        if ($result->num_rows == 0) {
            ApiResponse::error("Invalid email or password",401);
        }

        $admin = $result->fetch_assoc();

        if ($admin['status'] != 'active') {
            ApiResponse::error("Your account is inactive",403);
        }

        // Verify Password
        if (!password_verify($password, $admin['password_hash'])) {
            ApiResponse::error("Invalid email or password",401);
        }

        // Generate Token
        $token = bin2hex(random_bytes(32));

        $update = $this->conn->prepare(
            "UPDATE tbl_admin
             SET api_token = ?, last_login = NOW()
             WHERE id = ?"
        );

        if ($update) {
            $update->bind_param(
                "si",
                $token,
                $admin['id']
            );
            $update->execute();
            $update->close();
        }

        ApiResponse::success(
            [
                "id" => (int)$admin['id'],
                "name" => $admin['name'],
                "email" => $admin['email'],
                "role" => $admin['role'],
                "society_id" => $admin['society_id'],
                "society_name" => $admin['society_name'],
                "api_token" => $token
            ],
            "Login successful"
        );
    }
}