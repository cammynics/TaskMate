<?php
declare(strict_types=1);

final class AuthController extends Controller
{
    public function __construct(private User $users) {}

    public function login(): void
    {
        if (!empty($_SESSION['user_id'])) {
            $this->redirect('dashboard');
        }
        $error = null;
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            verifyCsrf();
            $login = trim((string)($_POST['login'] ?? ''));
            $password = (string)($_POST['password'] ?? '');
            $user = $login !== '' ? $this->users->findByLogin($login) : null;
            if ($user && password_verify($password, $user['password'])) {
                session_regenerate_id(true);
                $_SESSION['user_id'] = (int)$user['user_id'];
                $_SESSION['fullname'] = $user['fullname'];
                flash('success', 'Welcome back, ' . $user['fullname'] . '!');
                $this->redirect('dashboard');
            }
            $error = 'The username/email or password is incorrect.';
        }
        $this->render('auth/login', ['error' => $error], 'guest');
    }

    public function register(): void
    {
        if (!empty($_SESSION['user_id'])) {
            $this->redirect('dashboard');
        }
        $error = null;
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            verifyCsrf();
            $fullname = trim((string)($_POST['fullname'] ?? ''));
            $username = trim((string)($_POST['username'] ?? ''));
            $email = trim((string)($_POST['email'] ?? ''));
            $password = (string)($_POST['password'] ?? '');
            $confirm = (string)($_POST['confirm_password'] ?? '');
            if ($fullname === '' || $username === '' || $email === '' || $password === '' || $confirm === '') {
                $error = 'Please complete every field.';
            } elseif (mb_strlen($fullname) > 100 || !preg_match('/^[A-Za-z0-9_.-]{3,50}$/', $username) || !filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($email) > 100) {
                $error = 'Check your name, username (3–50 letters, numbers, dots, underscores or hyphens), and email address.';
            } elseif (strlen($password) < 8) {
                $error = 'Your password must be at least 8 characters.';
            } elseif ($password !== $confirm) {
                $error = 'The passwords do not match.';
            } else {
                try {
                    $this->users->create($fullname, $username, $email, password_hash($password, PASSWORD_DEFAULT));
                    flash('success', 'Your account is ready. Please sign in.');
                    $this->redirect('login');
                } catch (PDOException $exception) {
                    if ($exception->getCode() === '23000') {
                        $error = 'That username or email address is already registered.';
                    } else {
                        throw $exception;
                    }
                }
            }
        }
        $this->render('auth/register', ['error' => $error], 'guest');
    }

    public function logout(): void
    {
        $this->postOnly();
        $_SESSION = [];
        if (ini_get('session.use_cookies')) {
            $params = session_get_cookie_params();
            setcookie(session_name(), '', time() - 42000, $params['path'], $params['domain'], $params['secure'], $params['httponly']);
        }
        session_destroy();
        header('Location: index.php?page=login');
        exit;
    }
}
