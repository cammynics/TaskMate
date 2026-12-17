<section class="auth-card">
    <div class="eyebrow">GET STARTED</div>
    <h1>Create your account</h1>
    <p class="muted">Your tasks, organized your way.</p>
    <?php if ($error): ?><div class="notice notice-error"><?= e($error) ?></div><?php endif ?>
    <form method="post" action="<?= e(url('register')) ?>" class="stack-form">
        <?= csrfField() ?>
        <label>Full name<input name="fullname" maxlength="100" autocomplete="name" required value="<?= e($_POST['fullname'] ?? '') ?>"></label>
        <label>Username<input name="username" maxlength="50" autocomplete="username" required value="<?= e($_POST['username'] ?? '') ?>"></label>
        <label>Email address<input type="email" name="email" maxlength="100" autocomplete="email" required value="<?= e($_POST['email'] ?? '') ?>"></label>
        <div class="form-grid">
            <label>Password<input type="password" name="password" minlength="8" autocomplete="new-password" required></label>
            <label>Confirm password<input type="password" name="confirm_password" minlength="8" autocomplete="new-password" required></label>
        </div>
        <p class="field-hint">Use at least 8 characters. Usernames can contain letters, numbers, dots, underscores and hyphens.</p>
        <button class="button button-primary button-wide" type="submit">Create account <span>→</span></button>
    </form>
    <p class="auth-switch">Already have an account? <a href="<?= e(url('login')) ?>">Sign in</a></p>
</section>
