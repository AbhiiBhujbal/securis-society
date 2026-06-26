<?php
/**
 * Securis Smart Society Platform — Pet Handler
 * CLEAN: No warnings, pure JSON response.
 */

// Suppress all warnings and deprecations
error_reporting(0);
ini_set('display_errors', 0);
ini_set('log_errors', 1);
ini_set('error_log', __DIR__ . '/pets_errors.log');

require_once __DIR__ . '/../../../../include/security.php';
require_once __DIR__ . '/../../../../include/helpers.php';

if (!class_exists('ApiResponse')) {
    require_once __DIR__ . '/../ApiResponse.php';
}

class PetHandler {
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

    private function ensureTables() {
        $this->conn->query(
            "CREATE TABLE IF NOT EXISTS tbl_pets (
                id INT PRIMARY KEY AUTO_INCREMENT,
                resident_id INT NOT NULL,
                name VARCHAR(100) NOT NULL,
                species ENUM('dog','cat','bird','fish','rabbit','other') NOT NULL,
                breed VARCHAR(100) DEFAULT NULL,
                age_years INT DEFAULT NULL,
                color VARCHAR(50) DEFAULT NULL,
                photo VARCHAR(500) DEFAULT NULL,
                vaccination_json TEXT DEFAULT NULL,
                registration_number VARCHAR(100) DEFAULT NULL,
                is_neutered TINYINT(1) DEFAULT 0,
                notes TEXT DEFAULT NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                INDEX(resident_id)
            )"
        );
        $this->conn->query("ALTER TABLE tbl_pets MODIFY id INT NOT NULL AUTO_INCREMENT");
    }

    private function uploadFile($file, $folder = 'pets') {
        if (function_exists('uploadFile')) {
            return uploadFile($file, $folder);
        }
        $uploadDir = $_SERVER['DOCUMENT_ROOT'] . '/community/uploads/' . $folder . '/';
        if (!file_exists($uploadDir)) mkdir($uploadDir, 0777, true);
        $ext = strtolower(pathinfo($file['name'], PATHINFO_EXTENSION));
        $allowed = ['jpg','jpeg','png','webp','gif'];
        if (!in_array($ext, $allowed)) {
            return ['error' => 'Invalid file type. Allowed: ' . implode(', ', $allowed)];
        }
        $fileName = uniqid() . '.' . $ext;
        $targetPath = $uploadDir . $fileName;
        if (move_uploaded_file($file['tmp_name'], $targetPath)) {
            return ['path' => '/community/uploads/' . $folder . '/' . $fileName, 'name' => $fileName];
        }
        return ['error' => 'Failed to upload file'];
    }

    // ======================================================================
    // ROUTING
    // ======================================================================

    public function handle($method, $action, $id) {
        try {
            $this->user = $this->auth->authenticate();
            $this->societyId = $this->auth->requireSociety();

            switch ($method) {
                case 'GET':
                    if ($action === 'society') {
                        $this->getSocietyPets();
                    } elseif ($id) {
                        $this->getPetDetail($id);
                    } else {
                        $this->listMyPets();
                    }
                    break;

                case 'POST':
                    if ($id && $action === 'vaccinations') {
                        $this->addVaccination($id);
                    } elseif (!$id) {
                        $this->registerPet();
                    } else {
                        ApiResponse::error('Invalid action', 400);
                    }
                    break;

                case 'PUT':
                    if ($id) {
                        $this->updatePet($id);
                    } else {
                        ApiResponse::error('Pet ID is required', 400);
                    }
                    break;

                case 'DELETE':
                    if ($id) {
                        $this->deletePet($id);
                    } else {
                        ApiResponse::error('Pet ID is required', 400);
                    }
                    break;

                default:
                    ApiResponse::error('Method not allowed', 405);
            }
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

    // ======================================================================
    // GET /pets/society
    // ======================================================================

    private function getSocietyPets() {
        $societyId = $this->societyId;

        $sql = "SELECT p.*, 
                       u.name as owner_name, f.flat_number,
                       r.id as resident_id
                FROM tbl_pets p
                JOIN tbl_resident r ON r.id = p.resident_id
                JOIN tbl_user u ON u.id = r.user_id
                JOIN tbl_flat f ON f.id = r.flat_id
                WHERE r.society_id = ? AND r.status = 'approved'
                ORDER BY p.created_at DESC";

        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param('i', $societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        $pets = [];
        while ($row = $result->fetch_assoc()) {
            $pets[] = $this->formatPet($row);
        }
        $stmt->close();

        ApiResponse::success(['pets' => $pets], 'Success');
    }

    // ======================================================================
    // GET /pets
    // ======================================================================

    private function listMyPets() {
        $residentId = $this->auth->getResidentId();
        if (!$residentId) {
            ApiResponse::error('You are not a registered resident');
        }

        $sql = "SELECT p.*, u.name as owner_name, f.flat_number
                FROM tbl_pets p
                JOIN tbl_resident r ON r.id = p.resident_id
                JOIN tbl_user u ON u.id = r.user_id
                JOIN tbl_flat f ON f.id = r.flat_id
                WHERE p.resident_id = ?";

        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param('i', $residentId);
        $stmt->execute();
        $result = $stmt->get_result();

        $pets = [];
        while ($row = $result->fetch_assoc()) {
            $pets[] = $this->formatPet($row);
        }
        $stmt->close();

        ApiResponse::success(['pets' => $pets], 'Success');
    }

    // ======================================================================
    // GET /pets/{id}
    // ======================================================================

    private function getPetDetail($id) {
        $residentId = $this->auth->getResidentId();
        $societyId = $this->societyId;

        $sql = "SELECT p.*, u.name as owner_name, f.flat_number,
                       CASE WHEN p.resident_id = ? THEN 1 ELSE 0 END as is_owner
                FROM tbl_pets p
                JOIN tbl_resident r ON r.id = p.resident_id
                JOIN tbl_user u ON u.id = r.user_id
                JOIN tbl_flat f ON f.id = r.flat_id
                WHERE p.id = ? AND r.society_id = ?";

        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param('iii', $residentId, $id, $societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::notFound('Pet not found');
        }

        $row = $result->fetch_assoc();
        $pet = $this->formatPet($row);
        $pet['is_owner'] = (bool)$row['is_owner'];
        $pet['vaccinations'] = $this->safeDecodeVaccinations($row['vaccination_json']);
        $stmt->close();

        ApiResponse::success($pet, 'Pet details retrieved');
    }

    // ======================================================================
    // POST /pets
    // ======================================================================

    private function registerPet() {
        $residentId = $this->auth->getResidentId();
        if (!$residentId) {
            ApiResponse::error('You must be a resident to register a pet');
        }

        $name = sanitizeInput($this->input['name'] ?? '');
        $species = sanitizeInput($this->input['species'] ?? '');
        $breed = sanitizeInput($this->input['breed'] ?? '');
        $age = isset($this->input['age']) ? (int)$this->input['age'] : null;
        $color = sanitizeInput($this->input['color'] ?? '');
        $registrationNumber = sanitizeInput($this->input['registration_number'] ?? '');
        $isNeutered = isset($this->input['is_neutered']) ? (int)$this->input['is_neutered'] : 0;
        $notes = sanitizeInput($this->input['notes'] ?? '');

        if (empty($name)) ApiResponse::error('Pet name is required', 400);
        $allowedSpecies = ['dog','cat','bird','fish','rabbit','other'];
        if (!in_array($species, $allowedSpecies)) ApiResponse::error('Invalid species', 400);

        $photo = null;
        if (isset($_FILES['photo']) && $_FILES['photo']['error'] === UPLOAD_ERR_OK) {
            $upload = $this->uploadFile($_FILES['photo'], 'pets');
            if (isset($upload['error'])) ApiResponse::error($upload['error'], 400);
            $photo = $upload['path'];
        }

        // Initial vaccination_json is null
        $vaccinationJson = null;

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_pets (resident_id, name, species, breed, age_years, color, photo, registration_number, is_neutered, notes, vaccination_json)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
        );
        $stmt->bind_param(
            'isssisssiss',
            $residentId, $name, $species, $breed, $age,
            $color, $photo, $registrationNumber, $isNeutered,
            $notes, $vaccinationJson
        );

        if (!$stmt->execute()) {
            ApiResponse::error('Failed to register pet: ' . $stmt->error, 500);
        }

        $petId = $stmt->insert_id;
        $stmt->close();

        $this->fetchAndRespond($petId, 'Pet registered successfully', 201);
    }

    // ======================================================================
    // PUT /pets/{id}
    // ======================================================================

    private function updatePet($id) {
        $residentId = $this->auth->getResidentId();
        if (!$residentId) ApiResponse::error('You are not a resident');

        $check = $this->conn->prepare("SELECT id FROM tbl_pets WHERE id = ? AND resident_id = ?");
        $check->bind_param('ii', $id, $residentId);
        $check->execute();
        if ($check->get_result()->num_rows === 0) {
            ApiResponse::forbidden('You can only edit your own pets');
        }
        $check->close();

        $fields = [];
        $params = [];
        $types = '';

        if (isset($this->input['name'])) {
            $fields[] = 'name = ?';
            $params[] = sanitizeInput($this->input['name']);
            $types .= 's';
        }
        if (isset($this->input['species'])) {
            $species = sanitizeInput($this->input['species']);
            if (!in_array($species, ['dog','cat','bird','fish','rabbit','other'])) ApiResponse::error('Invalid species', 400);
            $fields[] = 'species = ?';
            $params[] = $species;
            $types .= 's';
        }
        if (isset($this->input['breed'])) {
            $fields[] = 'breed = ?';
            $params[] = sanitizeInput($this->input['breed']);
            $types .= 's';
        }
        if (isset($this->input['age'])) {
            $fields[] = 'age_years = ?';
            $params[] = (int)$this->input['age'];
            $types .= 'i';
        }
        if (isset($this->input['color'])) {
            $fields[] = 'color = ?';
            $params[] = sanitizeInput($this->input['color']);
            $types .= 's';
        }
        if (isset($this->input['registration_number'])) {
            $fields[] = 'registration_number = ?';
            $params[] = sanitizeInput($this->input['registration_number']);
            $types .= 's';
        }
        if (isset($this->input['is_neutered'])) {
            $fields[] = 'is_neutered = ?';
            $params[] = (int)$this->input['is_neutered'];
            $types .= 'i';
        }
        if (isset($this->input['notes'])) {
            $fields[] = 'notes = ?';
            $params[] = sanitizeInput($this->input['notes']);
            $types .= 's';
        }

        if (isset($_FILES['photo']) && $_FILES['photo']['error'] === UPLOAD_ERR_OK) {
            $upload = $this->uploadFile($_FILES['photo'], 'pets');
            if (isset($upload['error'])) ApiResponse::error($upload['error'], 400);
            $fields[] = 'photo = ?';
            $params[] = $upload['path'];
            $types .= 's';
        }

        if (empty($fields)) ApiResponse::error('No fields to update', 400);

        $sql = "UPDATE tbl_pets SET " . implode(', ', $fields) . " WHERE id = ?";
        $params[] = $id;
        $types .= 'i';

        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param($types, ...$params);
        if (!$stmt->execute()) ApiResponse::error('Failed to update pet', 500);
        $stmt->close();

        $this->fetchAndRespond($id, 'Pet updated successfully');
    }

    // ======================================================================
    // DELETE /pets/{id}
    // ======================================================================

    private function deletePet($id) {
        $residentId = $this->auth->getResidentId();
        if (!$residentId) ApiResponse::error('You are not a resident');

        $check = $this->conn->prepare("SELECT id FROM tbl_pets WHERE id = ? AND resident_id = ?");
        $check->bind_param('ii', $id, $residentId);
        $check->execute();
        if ($check->get_result()->num_rows === 0) {
            ApiResponse::forbidden('You can only delete your own pets');
        }
        $check->close();

        $stmt = $this->conn->prepare("DELETE FROM tbl_pets WHERE id = ?");
        $stmt->bind_param('i', $id);
        if (!$stmt->execute()) ApiResponse::error('Failed to delete pet', 500);
        $stmt->close();

        ApiResponse::success(null, 'Pet deleted successfully');
    }

    // ======================================================================
    // POST /pets/{id}/vaccinations
    // ======================================================================

    private function addVaccination($petId) {
        $residentId = $this->auth->getResidentId();
        if (!$residentId) ApiResponse::error('You are not a resident');

        $check = $this->conn->prepare("SELECT id, vaccination_json FROM tbl_pets WHERE id = ? AND resident_id = ?");
        $check->bind_param('ii', $petId, $residentId);
        $check->execute();
        $result = $check->get_result();
        if ($result->num_rows === 0) {
            ApiResponse::forbidden('You can only add vaccination to your own pets');
        }
        $row = $result->fetch_assoc();
        $check->close();

        $vaccineName = sanitizeInput($this->input['vaccine_name'] ?? '');
        $dateAdministered = sanitizeInput($this->input['date_administered'] ?? '');
        $nextDueDate = sanitizeInput($this->input['next_due_date'] ?? '');

        if (empty($vaccineName)) ApiResponse::error('Vaccine name is required', 400);
        if (empty($dateAdministered)) ApiResponse::error('Date administered is required', 400);

        $vaccinations = $this->safeDecodeVaccinations($row['vaccination_json']);
        $vaccinations[] = [
            'name' => $vaccineName,
            'date' => $dateAdministered,
            'next_due_date' => $nextDueDate ?: null,
        ];

        $newJson = json_encode($vaccinations);

        $stmt = $this->conn->prepare("UPDATE tbl_pets SET vaccination_json = ? WHERE id = ?");
        $stmt->bind_param('si', $newJson, $petId);
        if (!$stmt->execute()) ApiResponse::error('Failed to add vaccination', 500);
        $stmt->close();

        $this->fetchAndRespond($petId, 'Vaccination added successfully');
    }

    // ======================================================================
    // HELPERS
    // ======================================================================

    private function safeDecodeVaccinations($json) {
        if (empty($json)) {
            return [];
        }
        $decoded = json_decode($json, true);
        return is_array($decoded) ? $decoded : [];
    }

    private function fetchAndRespond($petId, $message, $code = 200) {
        $residentId = $this->auth->getResidentId();
        $societyId = $this->societyId;

        $sql = "SELECT p.*, u.name as owner_name, f.flat_number,
                       CASE WHEN p.resident_id = ? THEN 1 ELSE 0 END as is_owner
                FROM tbl_pets p
                JOIN tbl_resident r ON r.id = p.resident_id
                JOIN tbl_user u ON u.id = r.user_id
                JOIN tbl_flat f ON f.id = r.flat_id
                WHERE p.id = ? AND r.society_id = ?";

        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param('iii', $residentId, $petId, $societyId);
        $stmt->execute();
        $row = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        if (!$row) ApiResponse::notFound('Pet not found');

        $pet = $this->formatPet($row);
        $pet['is_owner'] = (bool)$row['is_owner'];
        $pet['vaccinations'] = $this->safeDecodeVaccinations($row['vaccination_json']);

        if ($code === 201) {
            ApiResponse::created($pet, $message);
        } else {
            ApiResponse::success($pet, $message);
        }
    }

    private function formatPet($row) {
        return [
            'id' => (int)$row['id'],
            'resident_id' => (int)$row['resident_id'],
            'name' => $row['name'],
            'species' => $row['species'],
            'breed' => $row['breed'],
            'age' => $row['age_years'] !== null ? (int)$row['age_years'] : null,
            'age_years' => $row['age_years'],
            'color' => $row['color'],
            'photoUrl' => $row['photo'],
            'photo' => $row['photo'],
            'registration_number' => $row['registration_number'],
            'is_neutered' => (bool)$row['is_neutered'],
            'notes' => $row['notes'],
            'created_at' => $row['created_at'],
            'owner_name' => $row['owner_name'] ?? null,
            'flat_number' => $row['flat_number'] ?? null,
            'vaccination_json' => $row['vaccination_json'],
        ];
    }
}