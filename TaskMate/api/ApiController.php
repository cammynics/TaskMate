<?php
declare(strict_types=1);

final class ApiException extends RuntimeException
{
    public function __construct(
        public readonly int $httpStatus,
        public readonly string $errorCode,
        string $message,
        public readonly array $details = []
    ) {
        parent::__construct($message);
    }
}

function apiResponse(int $status, mixed $data = null, string $message = 'OK', ?array $meta = null): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode([
        'success' => true,
        'data' => $data,
        'message' => $message,
        'error' => null,
        'meta' => $meta,
    ], JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE);
    exit;
}

function apiFailure(int $status, string $code, string $message, array $details = []): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode([
        'success' => false,
        'data' => null,
        'message' => $message,
        'error' => ['code' => $code, 'details' => (object)$details],
        'meta' => null,
    ], JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE);
    exit;
}

final class ApiController
{
    private const TOKEN_LIFETIME = 604800;
    private const STATUSES = ['Pending', 'In Progress', 'Completed'];
    private const PRIORITIES = ['Low', 'Medium', 'High'];

    public function __construct(
        private User $users,
        private Task $tasks,
        private Category $categories,
        private ActivityLog $logs
    ) {}

    public function dispatch(string $route): never
    {
        $route = trim($route, '/');
        $method = strtoupper((string)($_SERVER['REQUEST_METHOD'] ?? 'GET'));

        if (in_array($route, ['auth/register', 'auth/login', 'auth/logout'], true)) {
            if ($method !== 'POST') {
                throw new ApiException(405, 'METHOD_NOT_ALLOWED', 'This endpoint requires POST.', ['allowed_methods' => ['POST']]);
            }
        }
        if ($route === 'auth/register' && $method === 'POST') $this->register();
        if ($route === 'auth/login' && $method === 'POST') $this->login();
        if ($route === 'auth/logout' && $method === 'POST') $this->logout();

        $userId = $this->authenticatedUserId();
        $allowedMethods = [
            'auth/me' => ['GET'],
            'profile' => ['GET', 'PUT', 'PATCH'],
            'profile/password' => ['PUT'],
            'dashboard' => ['GET'],
            'tasks' => ['GET', 'POST'],
            'categories' => ['GET', 'POST'],
            'calendar' => ['GET'],
            'activity' => ['GET'],
        ];
        if (isset($allowedMethods[$route]) && !in_array($method, $allowedMethods[$route], true)) {
            throw new ApiException(405, 'METHOD_NOT_ALLOWED', 'Method not allowed for this endpoint.', ['allowed_methods' => $allowedMethods[$route]]);
        }
        if (preg_match('#^profile/([^/]+)$#', $route, $profileMatch) && $profileMatch[1] === 'password' && $method !== 'PUT') {
            throw new ApiException(405, 'METHOD_NOT_ALLOWED', 'Password changes require PUT.', ['allowed_methods' => ['PUT']]);
        }
        if ($route === 'auth/me' && $method === 'GET') $this->profile($userId);
        if ($route === 'profile' && $method === 'GET') $this->profile($userId);
        if ($route === 'profile' && in_array($method, ['PUT', 'PATCH'], true)) $this->updateProfile($userId);
        if ($route === 'profile/password' && $method === 'PUT') $this->changePassword($userId);
        if ($route === 'dashboard' && $method === 'GET') $this->dashboard($userId);
        if ($route === 'tasks' && $method === 'GET') $this->listTasks($userId);
        if ($route === 'tasks' && $method === 'POST') $this->createTask($userId);
        if (preg_match('#^tasks/([1-9][0-9]*)$#', $route, $match)) {
            $taskId = (int)$match[1];
            if ($method === 'GET') $this->getTask($userId, $taskId);
            if (in_array($method, ['PUT', 'PATCH'], true)) $this->updateTask($userId, $taskId);
            if ($method === 'DELETE') $this->deleteTask($userId, $taskId);
        }
        if (preg_match('#^tasks/([1-9][0-9]*)/complete$#', $route, $match) && in_array($method, ['POST', 'PATCH'], true)) {
            $this->completeTask($userId, (int)$match[1]);
        }
        if ($route === 'categories' && $method === 'GET') $this->listCategories($userId);
        if ($route === 'categories' && $method === 'POST') $this->createCategory($userId);
        if (preg_match('#^categories/([1-9][0-9]*)$#', $route, $match)) {
            $categoryId = (int)$match[1];
            if (in_array($method, ['PUT', 'PATCH'], true)) $this->updateCategory($userId, $categoryId);
            if ($method === 'DELETE') $this->deleteCategory($userId, $categoryId);
        }
        if ($route === 'calendar' && $method === 'GET') $this->calendar($userId);
        if ($route === 'activity' && $method === 'GET') $this->activity($userId);

        apiFailure(404, 'NOT_FOUND', 'API endpoint not found.');
    }

    private function register(): never
    {
        $input = $this->input();
        $fullname = trim($this->string($input, 'fullname'));
        $username = trim($this->string($input, 'username'));
        $email = trim($this->string($input, 'email'));
        $password = $this->string($input, 'password');
        $confirm = $this->string($input, 'confirm_password');

        $errors = [];
        if ($fullname === '' || mb_strlen($fullname) > 100) $errors['fullname'] = 'Full name is required and must be 100 characters or fewer.';
        if (!preg_match('/^[A-Za-z0-9_.-]{3,50}$/', $username)) $errors['username'] = 'Username must be 3–50 letters, numbers, dots, underscores or hyphens.';
        if (!filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($email) > 100) $errors['email'] = 'Enter a valid email address (maximum 100 characters).';
        if (strlen($password) < 8) $errors['password'] = 'Password must be at least 8 characters.';
        if ($password !== $confirm) $errors['confirm_password'] = 'Passwords do not match.';
        if ($errors) throw new ApiException(422, 'VALIDATION_ERROR', 'Please correct the highlighted fields.', $errors);

        try {
            $this->users->create($fullname, $username, $email, password_hash($password, PASSWORD_DEFAULT));
        } catch (PDOException $exception) {
            if ($exception->getCode() === '23000') {
                throw new ApiException(409, 'ACCOUNT_EXISTS', 'That username or email address is already registered.');
            }
            throw $exception;
        }
        $user = $this->users->findByLogin($username);
        if (!$user) throw new RuntimeException('Newly-created user could not be loaded.');
        $this->startAuthenticatedSession((int)$user['user_id'], $user['fullname']);
        apiResponse(201, $this->authData($user), 'Account created.');
    }

    private function login(): never
    {
        $input = $this->input();
        $login = trim($this->string($input, 'login'));
        $password = $this->string($input, 'password');
        $user = $login !== '' ? $this->users->findByLogin($login) : null;
        if (!$user || !password_verify($password, $user['password'])) {
            throw new ApiException(401, 'INVALID_CREDENTIALS', 'The username/email or password is incorrect.');
        }
        $this->startAuthenticatedSession((int)$user['user_id'], $user['fullname']);
        apiResponse(200, $this->authData($user), 'Signed in.');
    }

    private function logout(): never
    {
        $_SESSION = [];
        session_destroy();
        apiResponse(200, null, 'Signed out.');
    }

    private function authData(array $user): array
    {
        return [
            'token' => session_id(),
            'token_type' => 'Bearer',
            'expires_at' => gmdate(DATE_ATOM, (int)$_SESSION['_api_expires_at']),
            'user' => $this->publicUser($user),
        ];
    }

    private function startAuthenticatedSession(int $userId, string $fullname): void
    {
        if (!session_regenerate_id(true)) {
            throw new RuntimeException('Could not rotate API session identifier.');
        }
        $_SESSION['user_id'] = $userId;
        $_SESSION['fullname'] = $fullname;
        $_SESSION['_api_expires_at'] = time() + self::TOKEN_LIFETIME;
    }

    private function authenticatedUserId(): int
    {
        $expiresAt = (int)($_SESSION['_api_expires_at'] ?? 0);
        if (empty($_SESSION['user_id']) || $expiresAt < time()) {
            if ($expiresAt > 0) {
                $_SESSION = [];
                session_destroy();
            }
            throw new ApiException(401, 'UNAUTHENTICATED', 'A valid bearer token is required.');
        }
        return (int)$_SESSION['user_id'];
    }

    private function profile(int $userId): never
    {
        $user = $this->users->find($userId);
        if (!$user) throw new ApiException(401, 'UNAUTHENTICATED', 'The account for this token no longer exists.');
        apiResponse(200, $this->publicUser($user));
    }

    private function updateProfile(int $userId): never
    {
        $input = $this->input();
        $current = $this->users->find($userId);
        if (!$current) throw new ApiException(401, 'UNAUTHENTICATED', 'The account for this token no longer exists.');
        $fullname = trim($this->string($input, 'fullname', $current['fullname']));
        $username = trim($this->string($input, 'username', $current['username']));
        $email = trim($this->string($input, 'email', $current['email']));
        $errors = [];
        if ($fullname === '' || mb_strlen($fullname) > 100) $errors['fullname'] = 'Full name is required and must be 100 characters or fewer.';
        if (!preg_match('/^[A-Za-z0-9_.-]{3,50}$/', $username)) $errors['username'] = 'Username must be 3–50 letters, numbers, dots, underscores or hyphens.';
        if (!filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($email) > 100) $errors['email'] = 'Enter a valid email address (maximum 100 characters).';
        if ($errors) throw new ApiException(422, 'VALIDATION_ERROR', 'Please correct the highlighted fields.', $errors);

        try {
            $this->users->updateProfile($userId, $fullname, $username, $email);
        } catch (PDOException $exception) {
            if ($exception->getCode() === '23000') throw new ApiException(409, 'ACCOUNT_EXISTS', 'That username or email address is already in use.');
            throw $exception;
        }
        $_SESSION['fullname'] = $fullname;
        $updated = $this->users->find($userId);
        if (!$updated) throw new ApiException(404, 'NOT_FOUND', 'Account not found.');
        apiResponse(200, $this->publicUser($updated), 'Profile updated.');
    }

    private function changePassword(int $userId): never
    {
        $input = $this->input();
        $current = $this->string($input, 'current_password');
        $password = $this->string($input, 'password');
        $confirm = $this->string($input, 'confirm_password');
        $hash = $this->users->passwordHash($userId);
        if (!$hash || !password_verify($current, $hash)) {
            throw new ApiException(422, 'INVALID_CURRENT_PASSWORD', 'The current password is incorrect.');
        }
        if (strlen($password) < 8 || $password !== $confirm) {
            throw new ApiException(422, 'VALIDATION_ERROR', 'The new password must be at least 8 characters and both entries must match.', [
                'password' => 'At least 8 characters are required.',
                'confirm_password' => 'Passwords must match.',
            ]);
        }
        $this->users->updatePassword($userId, password_hash($password, PASSWORD_DEFAULT));
        $this->logs->record($userId, null, 'Changed password', 'Changed account password');
        apiResponse(200, null, 'Password changed.');
    }

    private function dashboard(int $userId): never
    {
        apiResponse(200, [
            'stats' => $this->tasks->dashboardStats($userId),
            'upcoming_deadlines' => array_map([$this, 'publicUpcomingTask'], $this->tasks->upcoming($userId, 6)),
            'recent_tasks' => array_map([$this, 'publicRecentTask'], $this->tasks->recent($userId, 5)),
            'recent_activities' => array_map([$this, 'publicActivity'], $this->logs->recent($userId, 5)),
        ]);
    }

    private function listTasks(int $userId): never
    {
        $page = $this->pageNumber('page', 1);
        $perPage = $this->pageNumber('per_page', 20, 100);
        $filters = [
            'search' => trim($this->queryString('search')),
            'status' => $this->queryString('status'),
            'priority' => $this->queryString('priority'),
            'category_id' => $this->queryString('category_id'),
        ];
        if ($filters['status'] !== '' && !in_array($filters['status'], self::STATUSES, true)) {
            throw new ApiException(422, 'VALIDATION_ERROR', 'Unsupported task status.', ['status' => self::STATUSES]);
        }
        if ($filters['priority'] !== '' && !in_array($filters['priority'], self::PRIORITIES, true)) {
            throw new ApiException(422, 'VALIDATION_ERROR', 'Unsupported task priority.', ['priority' => self::PRIORITIES]);
        }
        if ($filters['category_id'] !== '' && (!ctype_digit($filters['category_id']) || (int)$filters['category_id'] < 1)) {
            throw new ApiException(422, 'VALIDATION_ERROR', 'Category ID must be a positive integer.', ['category_id' => 'Invalid category ID.']);
        }
        $total = $this->tasks->countFiltered($userId, $filters);
        $rows = $this->tasks->filtered($userId, $filters, $perPage, ($page - 1) * $perPage);
        apiResponse(200, array_map([$this, 'publicTask'], $rows), 'Tasks loaded.', $this->pagination($page, $perPage, $total));
    }

    private function getTask(int $userId, int $taskId): never
    {
        $task = $this->tasks->find($userId, $taskId);
        if (!$task) throw new ApiException(404, 'NOT_FOUND', 'Task not found.');
        apiResponse(200, $this->publicTask($task));
    }

    private function createTask(int $userId): never
    {
        $input = $this->input();
        $data = $this->taskData($input);
        $taskId = $this->tasks->create($userId, $data);
        $this->logs->record($userId, $taskId, 'Created task', 'Created task: ' . $data['title']);
        $created = $this->tasks->find($userId, $taskId);
        if (!$created) throw new RuntimeException('Newly-created task could not be loaded.');
        apiResponse(201, $this->publicTask($created), 'Task created.');
    }

    private function updateTask(int $userId, int $taskId): never
    {
        $existing = $this->tasks->find($userId, $taskId);
        if (!$existing) throw new ApiException(404, 'NOT_FOUND', 'Task not found.');
        $input = $this->input();
        $data = $this->taskData($input, $existing);
        $this->tasks->update($userId, $taskId, $data);
        $this->logs->record($userId, $taskId, 'Updated task', 'Updated task: ' . $data['title']);
        $updated = $this->tasks->find($userId, $taskId);
        if (!$updated) throw new ApiException(404, 'NOT_FOUND', 'Task not found.');
        apiResponse(200, $this->publicTask($updated), 'Task updated.');
    }

    private function deleteTask(int $userId, int $taskId): never
    {
        $task = $this->tasks->find($userId, $taskId);
        if (!$task) throw new ApiException(404, 'NOT_FOUND', 'Task not found.');
        $this->logs->record($userId, $taskId, 'Deleted task', 'Deleted task: ' . $task['title']);
        $this->tasks->delete($userId, $taskId);
        apiResponse(200, ['task_id' => $taskId], 'Task deleted.');
    }

    private function completeTask(int $userId, int $taskId): never
    {
        $task = $this->tasks->find($userId, $taskId);
        if (!$task) throw new ApiException(404, 'NOT_FOUND', 'Task not found.');
        if ($task['status'] !== 'Completed') {
            $this->tasks->markCompleted($userId, $taskId);
            $this->logs->record($userId, $taskId, 'Completed task', 'Completed task: ' . $task['title']);
        }
        $completed = $this->tasks->find($userId, $taskId);
        if (!$completed) throw new ApiException(404, 'NOT_FOUND', 'Task not found.');
        apiResponse(200, $this->publicTask($completed), 'Task completed.');
    }

    private function taskData(array $input, ?array $existing = null): array
    {
        $title = trim($this->string($input, 'title', (string)($existing['title'] ?? '')));
        $descriptionValue = array_key_exists('description', $input)
            ? $input['description']
            : ($existing['description'] ?? null);
        if ($descriptionValue !== null && !is_string($descriptionValue)) {
            throw new ApiException(422, 'VALIDATION_ERROR', 'Please correct the task fields.', ['description' => 'Description must be a string or null.']);
        }
        $description = $descriptionValue !== null ? trim($descriptionValue) : null;
        if ($description !== null && strlen($description) > 60000) {
            throw new ApiException(422, 'VALIDATION_ERROR', 'Please correct the task fields.', ['description' => 'Description is too long.']);
        }

        $categoryRaw = array_key_exists('category_id', $input)
            ? $input['category_id']
            : ($existing['category_id'] ?? null);
        $categoryId = null;
        if ($categoryRaw !== null && $categoryRaw !== '') {
            if (!is_int($categoryRaw) && (!is_string($categoryRaw) || !ctype_digit($categoryRaw))) {
                throw new ApiException(422, 'VALIDATION_ERROR', 'Please correct the task fields.', ['category_id' => 'Choose a category belonging to your account, or null.']);
            }
            $categoryId = filter_var($categoryRaw, FILTER_VALIDATE_INT);
            if ($categoryId === false || $categoryId < 1 || !$this->categories->belongsToUser((int)$_SESSION['user_id'], (int)$categoryId)) {
                throw new ApiException(422, 'VALIDATION_ERROR', 'Please correct the task fields.', ['category_id' => 'Choose a category belonging to your account, or null.']);
            }
        }

        $priority = $this->string($input, 'priority', (string)($existing['priority'] ?? 'Medium'));
        $status = $this->string($input, 'status', (string)($existing['status'] ?? 'Pending'));
        $due = array_key_exists('due_date', $input)
            ? $input['due_date']
            : ($existing['due_date'] ?? null);
        if ($due === '') $due = null;
        $errors = [];
        if ($title === '' || mb_strlen($title) > 150) $errors['title'] = 'Title is required and must be 150 characters or fewer.';
        if (!in_array($priority, self::PRIORITIES, true)) $errors['priority'] = self::PRIORITIES;
        if (!in_array($status, self::STATUSES, true)) $errors['status'] = self::STATUSES;
        if ($due !== null && (!is_string($due) || !validDate($due))) $errors['due_date'] = 'Use YYYY-MM-DD or null.';
        if ($errors) throw new ApiException(422, 'VALIDATION_ERROR', 'Please correct the task fields.', $errors);

        return [
            'category_id' => $categoryId,
            'title' => $title,
            'description' => $description,
            'priority' => $priority,
            'status' => $status,
            'due_date' => $due,
        ];
    }

    private function listCategories(int $userId): never
    {
        apiResponse(200, array_map([$this, 'publicCategory'], $this->categories->all($userId)), 'Categories loaded.');
    }

    private function createCategory(int $userId): never
    {
        $input = $this->input();
        [$name, $description] = $this->categoryData($input);
        try {
            $this->categories->create($userId, $name, $description);
        } catch (PDOException $exception) {
            if ($exception->getCode() === '23000') throw new ApiException(409, 'CATEGORY_EXISTS', 'You already have a category with that name.');
            throw $exception;
        }
        $created = array_values(array_filter($this->categories->all($userId), static fn(array $item): bool => $item['category_name'] === $name));
        apiResponse(201, $this->publicCategory($created[0] ?? ['category_name' => $name, 'description' => $description]), 'Category created.');
    }

    private function updateCategory(int $userId, int $categoryId): never
    {
        $existing = $this->categories->find($userId, $categoryId);
        if (!$existing) throw new ApiException(404, 'NOT_FOUND', 'Category not found.');
        [$name, $description] = $this->categoryData($this->input(), $existing);
        try {
            $this->categories->update($userId, $categoryId, $name, $description);
        } catch (PDOException $exception) {
            if ($exception->getCode() === '23000') throw new ApiException(409, 'CATEGORY_EXISTS', 'You already have a category with that name.');
            throw $exception;
        }
        $updated = $this->categories->find($userId, $categoryId);
        if (!$updated) throw new ApiException(404, 'NOT_FOUND', 'Category not found.');
        apiResponse(200, $this->publicCategory($updated), 'Category updated.');
    }

    private function deleteCategory(int $userId, int $categoryId): never
    {
        if ($this->categories->hasForeignTaskReferences($userId, $categoryId)) {
            throw new ApiException(409, 'CATEGORY_IN_USE', 'This category is referenced by another account’s task and cannot be deleted.');
        }
        if (!$this->categories->delete($userId, $categoryId)) throw new ApiException(404, 'NOT_FOUND', 'Category not found.');
        apiResponse(200, ['category_id' => $categoryId], 'Category deleted. Tasks in this category were kept uncategorized.');
    }

    private function categoryData(array $input, ?array $existing = null): array
    {
        $name = trim($this->string($input, 'category_name', (string)($existing['category_name'] ?? '')));
        $descriptionValue = array_key_exists('description', $input)
            ? $input['description']
            : ($existing['description'] ?? null);
        if ($descriptionValue !== null && !is_string($descriptionValue)) {
            throw new ApiException(422, 'VALIDATION_ERROR', 'Please correct the category fields.', ['description' => 'Description must be a string or null.']);
        }
        $description = $descriptionValue !== null ? trim($descriptionValue) : null;
        $errors = [];
        if ($name === '' || mb_strlen($name) > 50) $errors['category_name'] = 'Category name is required and must be 50 characters or fewer.';
        if ($description !== null && mb_strlen($description) > 255) $errors['description'] = 'Description must be 255 characters or fewer.';
        if ($errors) throw new ApiException(422, 'VALIDATION_ERROR', 'Please correct the category fields.', $errors);
        return [$name, $description];
    }

    private function calendar(int $userId): never
    {
        $startInput = $this->queryString('start');
        $endInput = $this->queryString('end');
        if ($startInput !== '' || $endInput !== '') {
            if (!validDate($startInput) || !validDate($endInput) || $startInput === '' || $endInput === '' || $startInput > $endInput) {
                throw new ApiException(422, 'VALIDATION_ERROR', 'Provide a valid start and end date in YYYY-MM-DD format.');
            }
            $start = new DateTimeImmutable($startInput);
            $end = new DateTimeImmutable($endInput);
            if ($start->diff($end)->days > 366) throw new ApiException(422, 'DATE_RANGE_TOO_LARGE', 'Calendar date ranges cannot exceed 366 days.');
        } else {
            $dateInput = $this->queryString('date', date('Y-m-d'));
            if (!validDate($dateInput) || $dateInput === '') throw new ApiException(422, 'VALIDATION_ERROR', 'Date must use YYYY-MM-DD format.');
            $date = new DateTimeImmutable($dateInput);
            $view = $this->queryString('view', 'month');
            if ($view === 'week') {
                $start = $date->modify('monday this week');
                $end = $start->modify('+6 days');
            } elseif ($view === 'month') {
                $start = $date->modify('first day of this month');
                $end = $date->modify('last day of this month');
            } else {
                throw new ApiException(422, 'VALIDATION_ERROR', 'View must be either month or week.', ['view' => ['month', 'week']]);
            }
        }
        $tasks = $this->tasks->dueBetween($userId, $start->format('Y-m-d'), $end->format('Y-m-d'));
        $days = [];
        foreach ($tasks as $task) $days[$task['due_date']][] = $this->publicTask($task);
        apiResponse(200, [
            'start_date' => $start->format('Y-m-d'),
            'end_date' => $end->format('Y-m-d'),
            'days' => (object)$days,
        ]);
    }

    private function activity(int $userId): never
    {
        $page = $this->pageNumber('page', 1);
        $perPage = $this->pageNumber('per_page', 20, 100);
        $total = $this->logs->count($userId);
        apiResponse(
            200,
            array_map([$this, 'publicActivity'], $this->logs->recent($userId, $perPage, ($page - 1) * $perPage)),
            'Activity loaded.',
            $this->pagination($page, $perPage, $total)
        );
    }

    private function input(): array
    {
        $raw = file_get_contents('php://input');
        if ($raw === false || strlen($raw) > 1_048_576) {
            throw new ApiException(413, 'PAYLOAD_TOO_LARGE', 'Request bodies must be no larger than 1 MB.');
        }
        if (trim($raw) === '') return [];
        try {
            $input = json_decode($raw, false, 64, JSON_THROW_ON_ERROR);
        } catch (JsonException) {
            throw new ApiException(400, 'INVALID_JSON', 'Request body must contain valid JSON.');
        }
        if (!$input instanceof stdClass) {
            throw new ApiException(400, 'INVALID_JSON', 'Request body must be a JSON object.');
        }
        return get_object_vars($input);
    }

    private function string(array $input, string $key, string $default = ''): string
    {
        $value = array_key_exists($key, $input) ? $input[$key] : $default;
        if (!is_string($value)) {
            throw new ApiException(422, 'VALIDATION_ERROR', 'Please correct the request fields.', [$key => 'Must be a string.']);
        }
        return $value;
    }

    private function pageNumber(string $key, int $default, int $max = 1000000): int
    {
        $value = $_GET[$key] ?? $default;
        $number = filter_var($value, FILTER_VALIDATE_INT);
        if ($number === false || $number < 1 || $number > $max) {
            throw new ApiException(422, 'VALIDATION_ERROR', "{$key} is outside the allowed range.", [$key => 'Must be a positive integer.']);
        }
        return $number;
    }

    private function queryString(string $key, string $default = ''): string
    {
        $value = $_GET[$key] ?? $default;
        if (!is_string($value)) {
            throw new ApiException(422, 'VALIDATION_ERROR', 'Query parameters must be scalar strings.', [$key => 'Invalid query parameter.']);
        }
        return $value;
    }

    private function pagination(int $page, int $perPage, int $total): array
    {
        return [
            'page' => $page,
            'per_page' => $perPage,
            'total' => $total,
            'total_pages' => (int)ceil($total / $perPage),
        ];
    }

    private function publicUser(array $user): array
    {
        return [
            'user_id' => (int)$user['user_id'],
            'fullname' => $user['fullname'],
            'username' => $user['username'],
            'email' => $user['email'],
            'created_at' => $user['created_at'] ?? null,
        ];
    }

    private function publicTask(array $task): array
    {
        return [
            'task_id' => (int)$task['task_id'],
            'category_id' => $task['category_id'] !== null ? (int)$task['category_id'] : null,
            'category_name' => $task['category_name'] ?? null,
            'title' => $task['title'],
            'description' => $task['description'],
            'priority' => $task['priority'],
            'status' => $task['status'],
            'due_date' => $task['due_date'],
            'created_at' => $task['created_at'],
            'updated_at' => $task['updated_at'],
        ];
    }

    private function publicCategory(array $category): array
    {
        return [
            'category_id' => isset($category['category_id']) ? (int)$category['category_id'] : null,
            'category_name' => $category['category_name'],
            'description' => $category['description'] ?? null,
            'created_at' => $category['created_at'] ?? null,
            'task_count' => isset($category['task_count']) ? (int)$category['task_count'] : null,
        ];
    }

    private function publicActivity(array $activity): array
    {
        return [
            'log_id' => (int)$activity['log_id'],
            'task_id' => $activity['task_id'] !== null ? (int)$activity['task_id'] : null,
            'activity_type' => $activity['activity_type'],
            'activity_description' => $activity['activity_description'],
            'activity_date' => $activity['activity_date'],
        ];
    }

    private function publicUpcomingTask(array $task): array
    {
        return [
            'task_id' => (int)$task['task_id'],
            'title' => $task['title'],
            'due_date' => $task['due_date'],
            'priority' => $task['priority'],
            'status' => $task['status'],
        ];
    }

    private function publicRecentTask(array $task): array
    {
        return [
            'task_id' => (int)$task['task_id'],
            'title' => $task['title'],
            'status' => $task['status'],
            'updated_at' => $task['updated_at'],
            'category_name' => $task['category_name'],
        ];
    }
}
