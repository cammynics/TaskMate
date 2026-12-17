<div class="page-heading"><div class="eyebrow">ACCOUNT SETTINGS</div><h1>My profile</h1><p class="muted">Manage your account details and keep your sign-in secure.</p></div>
<div class="content-grid profile-grid">
    <section class="panel">
        <div class="panel-heading"><div><h2>Personal details</h2><p class="muted">Your name and account identity.</p></div></div>
        <form method="post" action="<?= e(url('profile-save')) ?>" class="stack-form">
            <?= csrfField() ?><input type="hidden" name="action" value="profile">
            <label>Full name<input name="fullname" maxlength="100" required value="<?= e($user['fullname'] ?? '') ?>"></label>
            <label>Username<input name="username" maxlength="50" required value="<?= e($user['username'] ?? '') ?>"></label>
            <label>Email address<input type="email" name="email" maxlength="100" required value="<?= e($user['email'] ?? '') ?>"></label>
            <div class="profile-meta">Member since <?= e(date('F j, Y', strtotime($user['created_at'] ?? 'now'))) ?></div>
            <button class="button button-primary" type="submit">Save profile</button>
        </form>
    </section>
    <section class="panel">
        <div class="panel-heading"><div><h2>Change password</h2><p class="muted">Choose a strong password you haven’t used elsewhere.</p></div></div>
        <form method="post" action="<?= e(url('profile-save')) ?>" class="stack-form">
            <?= csrfField() ?><input type="hidden" name="action" value="password">
            <label>Current password<input type="password" name="current_password" autocomplete="current-password" required></label>
            <label>New password<input type="password" name="password" minlength="8" autocomplete="new-password" required></label>
            <label>Confirm new password<input type="password" name="confirm_password" minlength="8" autocomplete="new-password" required></label>
            <p class="field-hint">At least 8 characters.</p>
            <button class="button button-primary" type="submit">Update password</button>
        </form>
    </section>
</div>
