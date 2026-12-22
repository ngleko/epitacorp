<?php
/**
 * SSO Keycloak pour GLPI (METIER-GLPI-01) — à lancer après configure-glpi.php. Idempotent.
 * Usage (sur la VM) : sudo -u www-data php configure-glpi-sso.php
 *
 * GLPI 12 n'a pas de client OIDC : oauth2-proxy (devant nginx) authentifie auprès de Keycloak
 * et nginx passe le login dans la variable serveur GLPI_SSO_USER (cf. nginx-glpi.conf).
 * GLPI l'utilise comme « Authentification externe », puis lit l'AD (LDAPS) pour la fiche
 * et applique les règles d'habilitation habituelles (APP_GLPI_*).
 * Retour arrière : ssovariables_id = 0 et ssologout_url = '' (le reste est inoffensif).
 */

require '/var/www/glpi/vendor/autoload.php';
$kernel = new \Glpi\Kernel\Kernel('production'); // doit rester global (utilisé par GLPI)
$kernel->boot();

$admin = new User();
if (!$admin->getFromDBbyName(getenv('GLPI_ADMIN_USER') ?: 'glpi-admin')) {
    fwrite(STDERR, "Compte admin GLPI introuvable\n");
    exit(1);
}
$auth = new Auth();
$auth->auth_succeded = true;
$auth->user = $admin;
Session::init($auth);
Session::changeProfile(4); // Super-Admin
Session::changeActiveEntities(0, true);

echo "13. Authentification externe (SSO Keycloak via oauth2-proxy)\n";
$var = new SsoVariable();
if (!$var->getFromDBByCrit(['name' => 'GLPI_SSO_USER'])) {
    $var->add([
        'name'    => 'GLPI_SSO_USER',
        'comment' => 'Login AD transmis par nginx après oauth2-proxy/Keycloak (non forgeable par un en-tête)',
    ]);
    echo "  + variable GLPI_SSO_USER\n";
}
if (!$var->isSafe()) {
    fwrite(STDERR, "GLPI juge GLPI_SSO_USER non sûre : arrêt\n");
    exit(1);
}

$keycloak_logout = 'https://sso.epitacorp.local/realms/epitacorp/protocol/openid-connect/logout'
    . '?client_id=glpi&post_logout_redirect_uri=' . rawurlencode('https://glpi.epitacorp.local/');
Config::setConfigurationValues('core', [
    'ssovariables_id'                         => $var->getID(),
    'existing_auth_server_field_clean_domain' => 1, // « user@epitacorp.local » -> « user »
    'ssologout_url'                           => 'https://glpi.epitacorp.local/oauth2/sign_out?rd='
        . rawurlencode($keycloak_logout),
]);

echo "OK\n";
