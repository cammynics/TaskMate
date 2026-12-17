<?php $currentPage = (string)($_GET['page'] ?? 'dashboard'); ?>
<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#f5f7fb">
    <title>TaskMate · <?= e(ucfirst($currentPage)) ?></title>
    <link rel="stylesheet" href="public/assets/css/app.css">
    <script src="public/assets/js/app.js" defer></script>
</head>
<body>
<div class="app-shell">
    <aside class="sidebar" id="sidebar">
        <a class="brand" href="<?= e(url('dashboard')) ?>"><span class="brand-mark">T</span> TaskMate</a>
        <div class="side-label">WORKSPACE</div>
        <nav class="nav-list" aria-label="Main navigation">
            <?php foreach ([
                'dashboard' => ['Overview', '⌂'],
                'tasks' => ['My tasks', '✓'],
                'categories' => ['Categories', '▦'],
                'calendar' => ['Calendar', '▣'],
                'activity' => ['Activity log', '↗'],
            ] as $route => [$label, $icon]): ?>
                <a class="nav-link <?= $currentPage === $route ? 'active' : '' ?>" href="<?= e(url($route)) ?>"><span class="nav-icon"><?= e($icon) ?></span><?= e($label) ?></a>
            <?php endforeach ?>
        </nav>
        <div class="sidebar-bottom">
            <a class="nav-link <?= $currentPage === 'profile' ? 'active' : '' ?>" href="<?= e(url('profile')) ?>"><span class="nav-icon">◉</span>My profile</a>
            <div class="user-mini"><span class="avatar"><?= e(strtoupper(substr((string)($_SESSION['fullname'] ?? 'U'), 0, 1))) ?></span><span class="user-mini-name"><?= e($_SESSION['fullname'] ?? 'User') ?><small>Personal workspace</small></span></div>
            <form method="post" action="<?= e(url('logout')) ?>" class="logout-form"><?= csrfField() ?><button class="nav-link nav-button" type="submit"><span class="nav-icon">↪</span>Sign out</button></form>
        </div>
    </aside>
    <main class="main-area">
        <header class="topbar"><button class="menu-toggle" type="button" aria-label="Toggle navigation" aria-expanded="false">☰</button><span class="topbar-title">Your personal workspace</span><a class="topbar-user" href="<?= e(url('profile')) ?>"><span class="avatar"><?= e(strtoupper(substr((string)($_SESSION['fullname'] ?? 'U'), 0, 1))) ?></span><span><?= e($_SESSION['fullname'] ?? 'User') ?></span></a></header>
        <div class="page-wrap">
            <?php if ($message = flash('success')): ?><div class="notice notice-success"><?= e($message) ?></div><?php endif ?>
            <?php if ($message = flash('error')): ?><div class="notice notice-error"><?= e($message) ?></div><?php endif ?>
            <?= $content ?>
        </div>
        <footer class="footer">TaskMate <span>·</span> Make room for what matters.</footer>
    </main>
</div>
</body>
</html>
