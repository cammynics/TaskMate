<?php
declare(strict_types=1);

require dirname(__DIR__) . '/config/App.php';
require dirname(__DIR__) . '/config/database.php';
require dirname(__DIR__) . '/core/helpers.php';
foreach (glob(dirname(__DIR__) . '/app/Models/*.php') ?: [] as $file) require_once $file;
require __DIR__ . '/ApiController.php';

date_default_timezone_set(env('APP_TIMEZONE', 'UTC'));
header('X-Content-Type-Options: nosniff');
header('Cache-Control: no-store');

$token = '';
$authorization = (string)(
    $_SERVER['HTTP_AUTHORIZATION']
    ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION']
    ?? ''
);
if ($authorization === '' && function_exists('getallheaders')) {
    foreach (getallheaders() as $name => $value) {
        if (strtolower((string)$name) === 'authorization') {
            $authorization = (string)$value;
            break;
        }
    }
}
if (preg_match('/^Bearer\s+([A-Za-z0-9,-]{16,128})$/i', $authorization, $matches)) {
    $token = $matches[1];
} elseif (preg_match('/^Bearer\s+/i', $authorization)) {
    http_response_code(401);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode([
        'success' => false,
        'data' => null,
        'message' => 'The bearer token is malformed.',
        'error' => ['code' => 'INVALID_TOKEN', 'details' => (object)[]],
        'meta' => null,
    ]);
    exit;
}

ini_set('session.use_strict_mode', '1');
ini_set('session.use_only_cookies', '0');
ini_set('session.use_cookies', '0');
ini_set('session.use_trans_sid', '0');
ini_set('session.gc_maxlifetime', '604800');
session_name('taskmate_api_session');
if ($token !== '') session_id($token);
session_start();

try {
    $db = Database::connection();
    $controller = new ApiController(
        new User($db),
        new Task($db),
        new Category($db),
        new ActivityLog($db)
    );
    $routeInput = $_GET['route'] ?? '';
    if (!is_string($routeInput)) {
        throw new ApiException(400, 'INVALID_ROUTE', 'Route must be a string.');
    }
    $route = $routeInput;
    if ($route === '') {
        $path = (string)(parse_url((string)($_SERVER['REQUEST_URI'] ?? ''), PHP_URL_PATH) ?: '');
        $route = preg_replace('#^.*/api/v1/?#', '', $path) ?? '';
    }
    $controller->dispatch($route);
} catch (ApiException $exception) {
    apiFailure($exception->httpStatus, $exception->errorCode, $exception->getMessage(), $exception->details);
} catch (Throwable $exception) {
    error_log('[TaskMate API] ' . $exception);
    apiFailure(500, 'INTERNAL_ERROR', 'The request could not be completed.');
}
