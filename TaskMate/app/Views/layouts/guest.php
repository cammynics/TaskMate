<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#f5f7fb">
    <title>TaskMate · <?= e(ucfirst((string)($_GET['page'] ?? 'welcome'))) ?></title>
    <link rel="stylesheet" href="public/assets/css/app.css">
</head>
<body class="guest-body">
    <main class="guest-shell">
        <a class="brand guest-brand" href="<?= e(url('login')) ?>"><span class="brand-mark">T</span> TaskMate</a>
        <?php if ($message = flash('success')): ?><div class="notice notice-success"><?= e($message) ?></div><?php endif ?>
        <?php if ($message = flash('error')): ?><div class="notice notice-error"><?= e($message) ?></div><?php endif ?>
        <?= $content ?>
        <p class="guest-foot">A little more focus, one task at a time.</p>
    </main>
</body>
</html>
