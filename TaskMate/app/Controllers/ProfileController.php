<?php
declare(strict_types=1);

final class ProfileController extends Controller
{
    public function __construct(private User $users, private ActivityLog $logs) {}

    public function index(): void
    {
        $userId = $this->requireAuth();
        $this->render('profile/index', ['user' => $this->users->find($userId)]);
    }

    public function save(): void
    {
        $userId = $this->requireAuth();
        $this->postOnly();
        $action = (string)($_POST['action'] ?? '');
        if ($action === 'profile') {
            $fullname = trim((string)($_POST['fullname'] ?? ''));
            $username = trim((string)($_POST['username'] ?? ''));
            $email = trim((string)($_POST['email'] ?? ''));
            if ($fullname === '' || mb_strlen($fullname) > 100 || !preg_match('/^[A-Za-z0-9_.-]{3,50}$/', $username) || !filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($email) > 100) {
                flash('error', 'Please check the name, username, and email address.');
                $this->redirect('profile');
            }
            try {
                $this->users->updateProfile($userId, $fullname, $username, $email);
                $_SESSION['fullname'] = $fullname;
                flash('success', 'Profile updated.');
            } catch (PDOException $exception) {
                if ($exception->getCode() === '23000') {
                    flash('error', 'That username or email address is already in use.');
                } else {
                    throw $exception;
                }
            }
        } elseif ($action === 'password') {
            $current = (string)($_POST['current_password'] ?? '');
            $password = (string)($_POST['password'] ?? '');
            $confirm = (string)($_POST['confirm_password'] ?? '');
            $hash = $this->users->passwordHash($userId);
            if (!$hash || !password_verify($current, $hash)) {
                flash('error', 'Your current password is incorrect.');
            } elseif (strlen($password) < 8 || $password !== $confirm) {
                flash('error', 'The new password must be at least 8 characters and both entries must match.');
            } else {
                $this->users->updatePassword($userId, password_hash($password, PASSWORD_DEFAULT));
                $this->logs->record($userId, null, 'Changed password', 'Changed account password');
                flash('success', 'Password changed.');
            }
        } else {
            flash('error', 'Invalid profile action.');
        }
        $this->redirect('profile');
    }
}
