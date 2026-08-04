<?php
class ApiResponse {
    public static function success($data = [], $message = 'Success', $code = 200) {
        http_response_code($code);
        echo json_encode(['success' => true, 'message' => $message, 'data' => $data, 'timestamp' => date('c')]);
        exit;
    }
    public static function error($message, $code = 400) {
        http_response_code($code);
        echo json_encode(['success' => false, 'message' => $message, 'timestamp' => date('c')]);
        exit;
    }
    public static function notFound($message = 'Not Found') {
        self::error($message, 404);
    }
    public static function unauthorized($message = 'Unauthorized') {
        self::error($message, 401);
    }
    public static function forbidden($message = 'Forbidden') {
        self::error($message, 403);
    }
    public static function internalError($message = 'Internal Server Error') {
        self::error($message, 500);
    }
    public static function created($data = [], $message = 'Created') {
        self::success($data, $message, 201);
    }
    public static function paginated($data, $total, $page, $perPage, $message = 'Success')
{
    http_response_code(200);

    echo json_encode([
        'success' => true,
        'message' => $message,
        'data' => $data,
        'pagination' => [
            'total' => (int)$total,
            'page' => (int)$page,
            'per_page' => (int)$perPage,
            'total_pages' => ceil($total / max($perPage, 1))
        ],
        'timestamp' => date('c')
    ]);

    exit;
}
}