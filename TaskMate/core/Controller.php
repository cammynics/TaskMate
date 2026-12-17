<?php
declare(strict_types=1);

abstract class Controller
{
    protected function render(string $view, array $data = [], string $layout = 'app'): void
    {
        extract($data, EXTR_SKIP);
        ob_start();
        require dirname(__DIR__) . '/app/Views/' . $view . '.php';
        $content = (string)ob_get_clean();
        require dirname(__DIR__) . '/app/Views/layouts/' . $layout . '.php';
    }

    protected function redirect(string $page, array $params = []): never
    {
        header('Location: ' . url($page, $params));
        exit;
    }

    protected function requireAuth(): int
    {
        if (empty($_SESSION['user_id'])) {
            flash('error', 'Please sign in to continue.');
            $this->redirect('login');
        }
        return (int)$_SESSION['user_id'];
    }

    protected function postOnly(): void
    {
        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            http_response_code(405);
            header('Allow: POST');
            exit('Method not allowed.');
        }
        verifyCsrf();
    }
}
