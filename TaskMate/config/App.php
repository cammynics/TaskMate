<?php
declare(strict_types=1);

function loadEnv(string $path): void
{
    if (!is_file($path)) {
        return;
    }

    foreach (file($path, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) ?: [] as $line) {
        $line = trim($line);
        if ($line === '' || str_starts_with($line, '#') || !str_contains($line, '=')) {
            continue;
        }
        [$name, $value] = explode('=', $line, 2);
        $name = trim($name);
        $value = trim($value);
        if ($name !== '' && !array_key_exists($name, $_ENV)) {
            $_ENV[$name] = trim($value, " \t\n\r\0\x0B\"'");
        }
    }
}

loadEnv(dirname(__DIR__) . DIRECTORY_SEPARATOR . '.env');

function env(string $key, string $default = ''): string
{
    return (string)($_ENV[$key] ?? $default);
}
