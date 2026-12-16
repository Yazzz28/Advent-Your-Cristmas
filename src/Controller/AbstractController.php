<?php

namespace App\Controller;

use Twig\Environment;
use Twig\Extension\DebugExtension;
use Twig\Loader\FilesystemLoader;

/**
 * Initialized some Controller common features (Twig...)
 */
abstract class AbstractController
{
    protected Environment $twig;

    public function __construct()
    {
        // Every POST must carry the session's CSRF token (forms add it with {{ csrf_token }}).
        $this->checkCsrf();

        // Debug only for local development: PHP built-in server or APP_DEBUG=1.
        $debug = PHP_SAPI === 'cli-server' || getenv('APP_DEBUG') === '1';

        $loader = new FilesystemLoader(APP_VIEW_PATH);
        $this->twig = new Environment(
            $loader,
            [
                'cache' => false,
                'debug' => $debug,
            ]
        );
        if ($debug) {
            $this->twig->addExtension(new DebugExtension());
        }
        $this->twig->addGlobal('session', $_SESSION);
        $this->twig->addGlobal('csrf_token', $this->csrfToken());
    }

    protected function csrfToken(): string
    {
        if (empty($_SESSION['csrf_token'])) {
            $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
        }

        return $_SESSION['csrf_token'];
    }

    private function checkCsrf(): void
    {
        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            return;
        }
        if (!hash_equals($this->csrfToken(), (string) ($_POST['_csrf'] ?? ''))) {
            http_response_code(403);
            header('Content-Type: application/json');
            echo json_encode(['error' => 'Jeton de sécurité invalide : rechargez la page et réessayez.']);
            exit();
        }
    }
}
