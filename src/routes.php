<?php

// list of accessible routes of your application, add every new route here
// key : route to match
// values : 1. controller name
//          2. method name
//          3. (optional) array of query string keys to send as parameter to the method
// e.g route '/item/edit?id=1' will execute $itemController->edit(1)
return [
    '' => ['HomeController', 'index',],
    'login' => ['SecurityController', 'login',],
    'signin' => ['SecurityController', 'signin',],
    'logout' => ['SecurityController', 'logout',],
    'forgot' => ['SecurityController', 'resetPassword'],
    'error404' => ['HomeController', 'pageError',],
    'user/dashboard' => ['DashboardUserController', 'dashboard'],
    'selectCadeauRandom' => ["DashboardUserController", "selectRandom"],
    'dashboard' => ['DashboardUserController', 'dashboard',],
];
