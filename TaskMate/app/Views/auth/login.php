<section class="auth-card">
    <div class="eyebrow">WELCOME BACK</div>
    <h1>Sign in to your tasks</h1>
    <p class="muted">Pick up where you left off.</p>
    <?php if ($error): ?><div class="notice notice-error"><?= e($error) ?></div><?php endif ?>
    <form method="post" action="<?= e(url('login')) ?>" class="stack-form">
        <?= csrfField() ?>
        <label>Username or email<input name="login" autocomplete="username" required autofocus value="<?= e($_POST['login'] ?? '') ?>"></label>
        <label>Password<input type="password" name="password" autocomplete="current-password" required></label>
        <button class="button button-primary button-wide" type="submit">Sign in <span>→</span></button>
    </form>
    <p class="auth-switch">New to TaskMate? <a href="<?= e(url('register')) ?>">Create an account</a></p>
</section>
