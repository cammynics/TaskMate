<?php
declare(strict_types=1);

require __DIR__ . '/config/App.php';
require __DIR__ . '/config/database.php';
require __DIR__ . '/core/helpers.php';
require __DIR__ . '/core/Controller.php';

foreach (glob(__DIR__ . '/app/Models/*.php') ?: [] as $file) require_once $file;
foreach (glob(__DIR__ . '/app/Controllers/*.php') ?: [] as $file) require_once $file;

date_default_timezone_set(env('APP_TIMEZONE', 'UTC'));
$isHttps = !empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off';
session_name('taskmate_session');
session_set_cookie_params([
    'lifetime' => 0,
    'path' => '/',
    'secure' => $isHttps,
    'httponly' => true,
    'samesite' => 'Lax',
]);
session_start();

header('X-Content-Type-Options: nosniff');
header('X-Frame-Options: DENY');
header('Referrer-Policy: strict-origin-when-cross-origin');
header("Content-Security-Policy: default-src 'self'; style-src 'self'; script-src 'self'; img-src 'self' data:; base-uri 'self'; form-action 'self'; frame-ancestors 'none'");

try {
    $db = Database::connection();
    $users = new User($db);
    $tasks = new Task($db);
    $categories = new Category($db);
    $logs = new ActivityLog($db);
    $auth = new AuthController($users);
    $taskController = new TaskController($tasks, $categories, $logs);
    $categoryController = new CategoryController($categories);
    $page = (string)($_GET['page'] ?? (!empty($_SESSION['user_id']) ? 'dashboard' : 'login'));

    switch ($page) {
        case 'login': $auth->login(); break;
        case 'register': $auth->register(); break;
        case 'logout': $auth->logout(); break;
        case 'dashboard': (new DashboardController($tasks, $logs))->index(); break;
        case 'tasks': $taskController->index(); break;
        case 'task-new': $taskController->form(); break;
        case 'task-edit': $taskController->form(filter_var($_GET['id'] ?? null, FILTER_VALIDATE_INT) ?: 0); break;
        case 'task-save': $taskController->save(); break;
        case 'task-delete': $taskController->delete(); break;
        case 'task-complete': $taskController->complete(); break;
        case 'categories': $categoryController->index(); break;
        case 'category-save': $categoryController->save(); break;
        case 'category-delete': $categoryController->delete(); break;
        case 'calendar': (new CalendarController($tasks))->index(); break;
        case 'activity': (new ActivityController($logs))->index(); break;
        case 'profile': (new ProfileController($users, $logs))->index(); break;
        case 'profile-save': (new ProfileController($users, $logs))->save(); break;
        default:
            http_response_code(404);
            echo 'Page not found.';
    }
} catch (Throwable $exception) {
    error_log('[TaskMate] ' . $exception);
    http_response_code(500);
    echo '<!doctype html><html lang="en"><meta charset="utf-8"><title>TaskMate error</title><body><h1>Something went wrong</h1><p>The request could not be completed. Check the PHP error log for details.</p></body></html>';
}
