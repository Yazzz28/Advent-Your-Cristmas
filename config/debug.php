<?php

// Detailed Whoops error pages only for local development: PHP built-in server (php -S)
// or APP_DEBUG=1. Never in production, where they would expose code and server paths,
// and where Whoops (a require-dev package) is not installed.
if ((PHP_SAPI === 'cli-server' || getenv('APP_DEBUG') === '1') && class_exists(\Whoops\Run::class)) {
    $whoops = new \Whoops\Run();
    $whoops->prependHandler(new \Whoops\Handler\PrettyPageHandler());
    $whoops->register();
} else {
    ini_set('display_errors', '0');
}
