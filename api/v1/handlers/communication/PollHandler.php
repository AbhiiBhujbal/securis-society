<?php
/**
 * Securis Smart Society Platform — Poll Handler
 * COMPLETE & ERROR-FREE with AUTO_INCREMENT fix.
 */

require_once __DIR__ . '/../../../../include/helpers.php';
require_once __DIR__ . '/../../../../include/security.php';

if (!class_exists('ApiResponse')) {
    require_once __DIR__ . '/../ApiResponse.php';
}

class PollHandler {
    private $conn;
    private $auth;
    private $input;
    private $user;
    private $societyId;

    public function __construct($conn, $auth, $input) {
        $this->conn = $conn;
        $this->auth = $auth;
        $this->input = $input;
        $this->ensureTables();
    }

    /**
     * Create tables and ensure AUTO_INCREMENT on tbl_poll_vote.id.
     */
    private function ensureTables() {
        // tbl_poll
        $this->conn->query(
            "CREATE TABLE IF NOT EXISTS tbl_poll (
                id INT PRIMARY KEY AUTO_INCREMENT,
                society_id INT NOT NULL,
                question VARCHAR(500) NOT NULL,
                options_json TEXT NOT NULL,
                end_date DATETIME NOT NULL,
                is_active TINYINT(1) DEFAULT 1,
                created_by INT NOT NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                INDEX(society_id)
            )"
        );

        // tbl_poll_vote - ensure it exists and has AUTO_INCREMENT
        $this->conn->query(
            "CREATE TABLE IF NOT EXISTS tbl_poll_vote (
                id INT PRIMARY KEY AUTO_INCREMENT,
                poll_id INT NOT NULL,
                user_id INT NOT NULL,
                option_index INT NOT NULL,
                voted_at DATETIME NOT NULL,
                UNIQUE KEY unique_vote (poll_id, user_id)
            )"
        );

        // ✅ Force AUTO_INCREMENT on id column (fix for existing tables)
        $this->conn->query("ALTER TABLE tbl_poll_vote MODIFY id INT NOT NULL AUTO_INCREMENT");
    }

    /**
     * Main routing method.
     */
    public function handle($method, $action, $id) {
        try {
            $this->user = $this->auth->authenticate();
            $this->societyId = $this->auth->requireSociety();

            switch ($method) {
                case 'GET':
                    if ($id) {
                        $this->getPoll($id);
                    } else {
                        $this->listPolls();
                    }
                    break;

                case 'POST':
                    if ($id && $action === 'vote') {
                        $this->castVote($id);
                    } elseif (!$id) {
                        $this->createPoll();
                    } else {
                        ApiResponse::error('Invalid action', 400);
                    }
                    break;

                case 'DELETE':
                    if (!$id) {
                        ApiResponse::error('Poll ID is required', 400);
                    }
                    $this->deletePoll($id);
                    break;

                default:
                    ApiResponse::error('Method not allowed', 405);
            }
        } catch (Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Internal server error: ' . $e->getMessage(),
                'file' => $e->getFile(),
                'line' => $e->getLine(),
            ]);
            exit;
        }
    }

    // =========================================================================
    // GET /api/v1/polls
    // =========================================================================
    private function listPolls() {
        $page = getPage($this->input);
        $perPage = getPerPage($this->input);
        $offset = getOffset($page, $perPage);

        $countStmt = $this->conn->prepare(
            "SELECT COUNT(*) as total FROM tbl_poll WHERE society_id = ? AND is_active = 1"
        );
        $countStmt->bind_param('i', $this->societyId);
        $countStmt->execute();
        $total = $countStmt->get_result()->fetch_assoc()['total'];
        $countStmt->close();

        $stmt = $this->conn->prepare(
            "SELECT p.id, p.society_id, p.question, p.options_json, p.end_date,
                    p.is_active, p.created_by,
                    u.name as created_by_name, u.avatar as created_by_avatar
             FROM tbl_poll p
             LEFT JOIN tbl_user u ON u.id = p.created_by
             WHERE p.society_id = ? AND p.is_active = 1
             ORDER BY p.end_date DESC
             LIMIT ? OFFSET ?"
        );
        $stmt->bind_param('iii', $this->societyId, $perPage, $offset);
        $stmt->execute();
        $result = $stmt->get_result();

        $polls = [];
        while ($row = $result->fetch_assoc()) {
            $polls[] = $this->formatPoll($row, false);
        }
        $stmt->close();

        ApiResponse::paginated($polls, $total, $page, $perPage, 'Polls retrieved successfully');
    }

    // =========================================================================
    // GET /api/v1/polls/{id}
    // =========================================================================
    private function getPoll($id) {
        $stmt = $this->conn->prepare(
            "SELECT p.id, p.society_id, p.question, p.options_json, p.end_date,
                    p.is_active, p.created_by,
                    u.name as created_by_name, u.avatar as created_by_avatar
             FROM tbl_poll p
             LEFT JOIN tbl_user u ON u.id = p.created_by
             WHERE p.id = ? AND p.society_id = ? AND p.is_active = 1"
        );
        $stmt->bind_param('ii', $id, $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::notFound('Poll not found');
        }

        $poll = $this->formatPoll($result->fetch_assoc(), true);
        $stmt->close();

        ApiResponse::success($poll, 'Poll retrieved successfully');
    }

    // =========================================================================
    // POST /api/v1/polls
    // =========================================================================
    private function createPoll() {
        $this->auth->requirePrimary();

        $question = sanitizeInput($this->input['question'] ?? '');
        $options = $this->input['options'] ?? [];
        $endDate = sanitizeInput($this->input['end_date'] ?? '');

        if (empty($question)) {
            ApiResponse::error('Question is required', 400);
        }
        if (!is_array($options) || count($options) < 2) {
            ApiResponse::error('At least 2 options are required', 400);
        }
        if (count($options) > 10) {
            ApiResponse::error('Maximum 10 options allowed', 400);
        }
        if (empty($endDate)) {
            ApiResponse::error('End date is required', 400);
        }
        if (strtotime($endDate) <= time()) {
            ApiResponse::error('End date must be in the future', 400);
        }

        $sanitizedOptions = [];
        foreach ($options as $option) {
            $cleaned = sanitizeInput($option);
            if (empty($cleaned)) {
                ApiResponse::error('Option text cannot be empty', 400);
            }
            $sanitizedOptions[] = $cleaned;
        }

        $optionsJson = json_encode($sanitizedOptions);
        $userId = $this->auth->getUserId();

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_poll (society_id, question, options_json, end_date, is_active, created_by)
             VALUES (?, ?, ?, ?, 1, ?)"
        );
        $stmt->bind_param('isssi', $this->societyId, $question, $optionsJson, $endDate, $userId);

        if (!$stmt->execute()) {
            ApiResponse::error('Failed to create poll: ' . $stmt->error, 500);
        }

        $pollId = $stmt->insert_id;
        $stmt->close();

        $fetchStmt = $this->conn->prepare(
            "SELECT p.id, p.society_id, p.question, p.options_json, p.end_date,
                    p.is_active, p.created_by,
                    u.name as created_by_name, u.avatar as created_by_avatar
             FROM tbl_poll p
             LEFT JOIN tbl_user u ON u.id = p.created_by
             WHERE p.id = ?"
        );
        $fetchStmt->bind_param('i', $pollId);
        $fetchStmt->execute();
        $poll = $this->formatPoll($fetchStmt->get_result()->fetch_assoc(), true);
        $fetchStmt->close();

        ApiResponse::created($poll, 'Poll created successfully');
    }

    // =========================================================================
    // POST /api/v1/polls/{id}/vote
    // =========================================================================
    private function castVote($pollId) {
        try {
            $userId = $this->auth->getUserId();

            $stmt = $this->conn->prepare(
                "SELECT id, options_json, end_date, is_active FROM tbl_poll
                 WHERE id = ? AND society_id = ? AND is_active = 1"
            );
            if (!$stmt) {
                throw new Exception('Prepare failed: ' . $this->conn->error);
            }
            $stmt->bind_param('ii', $pollId, $this->societyId);
            $stmt->execute();
            $result = $stmt->get_result();
            if ($result->num_rows === 0) {
                ApiResponse::notFound('Poll not found');
                return;
            }
            $poll = $result->fetch_assoc();
            $stmt->close();

            if (strtotime($poll['end_date']) <= time()) {
                ApiResponse::error('This poll has ended', 400);
                return;
            }

            if (!isset($this->input['option_index']) || $this->input['option_index'] === null) {
                ApiResponse::error('option_index is required', 400);
                return;
            }
            $optionIndex = (int)$this->input['option_index'];

            $options = json_decode($poll['options_json'], true);
            if (!is_array($options)) {
                throw new Exception('Invalid options_json for poll ID ' . $pollId);
            }

            if ($optionIndex < 0 || $optionIndex >= count($options)) {
                ApiResponse::error('Invalid option index', 400);
                return;
            }

            $checkStmt = $this->conn->prepare(
                "SELECT id FROM tbl_poll_vote WHERE poll_id = ? AND user_id = ?"
            );
            if (!$checkStmt) {
                throw new Exception('Prepare check failed: ' . $this->conn->error);
            }
            $checkStmt->bind_param('ii', $pollId, $userId);
            $checkStmt->execute();
            if ($checkStmt->get_result()->num_rows > 0) {
                ApiResponse::error('You have already voted on this poll', 409);
                return;
            }
            $checkStmt->close();

            $voteStmt = $this->conn->prepare(
                "INSERT INTO tbl_poll_vote (poll_id, user_id, option_index, voted_at)
                 VALUES (?, ?, ?, NOW())"
            );
            if (!$voteStmt) {
                throw new Exception('Prepare insert failed: ' . $this->conn->error);
            }
            $voteStmt->bind_param('iii', $pollId, $userId, $optionIndex);
            if (!$voteStmt->execute()) {
                if ($this->conn->errno === 1062) {
                    ApiResponse::error('You have already voted on this poll', 409);
                    return;
                }
                throw new Exception('Insert failed: ' . $this->conn->error);
            }
            $voteStmt->close();

            $fetchStmt = $this->conn->prepare(
                "SELECT p.id, p.society_id, p.question, p.options_json, p.end_date,
                        p.is_active, p.created_by,
                        u.name as created_by_name, u.avatar as created_by_avatar
                 FROM tbl_poll p
                 LEFT JOIN tbl_user u ON u.id = p.created_by
                 WHERE p.id = ?"
            );
            $fetchStmt->bind_param('i', $pollId);
            $fetchStmt->execute();
            $updatedPoll = $this->formatPoll($fetchStmt->get_result()->fetch_assoc(), true);
            $fetchStmt->close();

            ApiResponse::success($updatedPoll, 'Vote cast successfully');

        } catch (Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Error: ' . $e->getMessage(),
                'file' => $e->getFile(),
                'line' => $e->getLine(),
            ]);
            exit;
        }
    }

    // =========================================================================
    // DELETE /api/v1/polls/{id}
    // =========================================================================
    private function deletePoll($id) {
        $this->auth->requirePrimary();

        $stmt = $this->conn->prepare(
            "SELECT id FROM tbl_poll WHERE id = ? AND society_id = ? AND is_active = 1"
        );
        $stmt->bind_param('ii', $id, $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::notFound('Poll not found');
        }
        $stmt->close();

        $deleteStmt = $this->conn->prepare(
            "UPDATE tbl_poll SET is_active = 0 WHERE id = ?"
        );
        $deleteStmt->bind_param('i', $id);
        if (!$deleteStmt->execute()) {
            ApiResponse::error('Failed to deactivate poll', 500);
        }
        $deleteStmt->close();

        ApiResponse::success(null, 'Poll deactivated successfully');
    }

    // =========================================================================
    // FORMATTERS
    // =========================================================================
    private function formatPoll($row, $detail = false) {
        $pollId = (int)$row['id'];
        $options = json_decode($row['options_json'], true);
        $isExpired = strtotime($row['end_date']) <= time();

        $formatted = [
            'id' => $pollId,
            'society_id' => (int)$row['society_id'],
            'question' => $row['question'],
            'end_date' => $row['end_date'],
            'is_active' => (bool)$row['is_active'],
            'is_expired' => $isExpired,
            'created_by' => [
                'id' => (int)$row['created_by'],
                'name' => $row['created_by_name'],
                'avatar' => $row['created_by_avatar'],
            ],
        ];

        $voteCounts = $this->getVoteCounts($pollId, count($options));
        $totalVotes = array_sum($voteCounts);

        $optionsData = [];
        for ($i = 0; $i < count($options); $i++) {
            $optionsData[] = [
                'index' => $i,
                'text' => $options[$i],
                'votes' => $voteCounts[$i],
            ];
        }

        $formatted['options'] = $optionsData;
        $formatted['total_votes'] = $totalVotes;

        if ($detail) {
            $userId = $this->auth->getUserId();
            $voteStmt = $this->conn->prepare(
                "SELECT option_index, voted_at FROM tbl_poll_vote WHERE poll_id = ? AND user_id = ?"
            );
            $voteStmt->bind_param('ii', $pollId, $userId);
            $voteStmt->execute();
            $voteResult = $voteStmt->get_result();

            if ($voteResult->num_rows > 0) {
                $vote = $voteResult->fetch_assoc();
                $formatted['user_vote'] = [
                    'has_voted' => true,
                    'option_index' => (int)$vote['option_index'],
                    'voted_at' => $vote['voted_at'],
                ];
            } else {
                $formatted['user_vote'] = [
                    'has_voted' => false,
                    'option_index' => null,
                    'voted_at' => null,
                ];
            }
            $voteStmt->close();
        }

        return $formatted;
    }

    private function getVoteCounts($pollId, $optionCount) {
        $counts = array_fill(0, $optionCount, 0);

        $stmt = $this->conn->prepare(
            "SELECT option_index, COUNT(*) as cnt
             FROM tbl_poll_vote
             WHERE poll_id = ?
             GROUP BY option_index"
        );
        if (!$stmt) {
            error_log("PollHandler: getVoteCounts prepare failed: " . $this->conn->error);
            return $counts;
        }
        $stmt->bind_param('i', $pollId);
        $stmt->execute();
        $result = $stmt->get_result();

        while ($row = $result->fetch_assoc()) {
            $idx = (int)$row['option_index'];
            if ($idx >= 0 && $idx < $optionCount) {
                $counts[$idx] = (int)$row['cnt'];
            }
        }
        $stmt->close();

        return $counts;
    }
}