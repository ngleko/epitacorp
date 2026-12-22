<?php
/**
 * Configuration EpitaCorp de GLPI (METIER-GLPI-01). Idempotent : relançable sans doublons.
 * Usage (sur la VM) :
 *   sudo -u www-data env SVC_GLPI_LDAP_PASSWORD=... SUPPORT_MAILBOX_PASSWORD=... \
 *        INVENTORY_BASIC_PASSWORD=... php configure-glpi.php
 * Secrets : glpi_creds.txt (racine du dépôt, non versionné).
 */

require '/var/www/glpi/vendor/autoload.php';
$kernel = new \Glpi\Kernel\Kernel('production'); // doit rester global (utilisé par GLPI)
$kernel->boot();

global $DB;

// Session en tant qu'admin local (certaines sauvegardes vérifient les droits « config »)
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
register_shutdown_function(function () {
    foreach ($_SESSION['MESSAGE_AFTER_REDIRECT'] ?? [] as $level => $msgs) {
        foreach ($msgs as $m) {
            echo "  [GLPI " . ($level == ERROR ? 'ERREUR' : 'info') . "] " . strip_tags($m) . "\n";
        }
    }
});

function env(string $k): string
{
    $v = getenv($k);
    if ($v === false || $v === '') {
        fwrite(STDERR, "Variable $k manquante\n");
        exit(1);
    }
    return $v;
}

/** Retourne l'id d'un objet existant (critères) ou le crée. */
function ensure(string $itemtype, array $where, array $input = []): int
{
    $item = new $itemtype();
    if ($item->getFromDBByCrit($where)) {
        if ($input) {
            $item->update(['id' => $item->getID()] + $input);
        }
        return $item->getID();
    }
    $id = $item->add($where + $input);
    if (!$id) {
        fwrite(STDERR, "Échec de création $itemtype " . json_encode($where) . "\n");
        exit(1);
    }
    echo "  + $itemtype « " . ($where['name'] ?? $id) . " »\n";
    return (int) $id;
}

/** Règle avec critères et actions (recréés à chaque passage pour rester alignés sur ce script). */
function ensureRule(string $sub_type, string $name, array $rule, array $criteria, array $actions): int
{
    $id = ensure('Rule', ['sub_type' => $sub_type, 'name' => $name], $rule + ['is_active' => 1, 'entities_id' => 0]);
    foreach ([RuleCriteria::class, RuleAction::class] as $cls) {
        (new $cls())->deleteByCriteria(['rules_id' => $id], true);
    }
    foreach ($criteria as [$field, $cond, $pattern]) {
        (new RuleCriteria())->add(['rules_id' => $id, 'criteria' => $field, 'condition' => $cond, 'pattern' => $pattern]);
    }
    foreach ($actions as [$type, $field, $value]) {
        (new RuleAction())->add(['rules_id' => $id, 'action_type' => $type, 'field' => $field, 'value' => $value]);
    }
    return $id;
}

$BASE      = 'DC=epitacorp,DC=local';
$SUPPORT   = 'helpdesk@epitacorp.fr';
$SUPPORT_N = 'Support informatique EpitaCorp';

echo "1. Configuration générale, notifications\n";
Config::setConfigurationValues('core', [
    'url_base'               => 'https://glpi.epitacorp.local',
    'url_base_api'           => 'https://glpi.epitacorp.local/api.php',
    'language'               => 'fr_FR',
    'timezone'               => 'Europe/Paris',
    'use_notifications'      => 1,
    'notifications_mailing'  => 1,
    'admin_email'            => $SUPPORT,
    'admin_email_name'       => $SUPPORT_N,
    'from_email'             => $SUPPORT,
    'from_email_name'        => $SUPPORT_N,
    'replyto_email'          => $SUPPORT,
    'replyto_email_name'     => $SUPPORT_N,
    'mailing_signature'      => "--\n$SUPPORT_N\nhttps://glpi.epitacorp.local",
    'show_link_in_mail'      => 1,
    'smtp_mode'              => MAIL_SMTPTLS,      // STARTTLS sur METIER-MAIL-01:25 (relais autorisé pour 10.0.30.0/24)
    'smtp_host'              => 'mail.epitacorp.local',
    'smtp_port'              => 25,
    'smtp_check_certificate' => 1,
    // Comptes locaux (secours) : mots de passe forts
    'use_password_security'  => 1,
    'password_min_length'    => 14,
    'is_users_auto_add'      => 1,                 // compte GLPI créé à la 1re connexion AD
]);

echo "2. Entité racine\n";
(new Entity())->update([
    'id'               => 0,
    'name'             => 'EpitaCorp',
    'enable_custom_css' => 1,                       // charte EpitaCorp (22/12/2026)
    'custom_css_code'  => file_get_contents(__DIR__ . '/epitacorp-glpi.css'),
    'auto_assign_mode' => Entity::AUTO_ASSIGN_CATEGORY_HARDWARE, // groupe de la catégorie, sinon du matériel
]);

echo "3. Annuaire AD (LDAPS)\n";
$ldap_id = ensure('AuthLDAP', ['name' => 'Annuaire EpitaCorp'], [
    'host'                 => 'ldaps://core-ad-02.epitacorp.local',
    'port'                 => 636,
    'basedn'               => "OU=EpitaCorp,$BASE",
    'rootdn'               => "CN=svc-glpi,OU=Comptes-Service,OU=EpitaCorp,$BASE",
    'rootdn_passwd'        => env('SVC_GLPI_LDAP_PASSWORD'),
    // Personnes actives uniquement, comptes de service exclus
    'condition'            => '(&(objectClass=user)(objectCategory=person)'
        . '(!(userAccountControl:1.2.840.113556.1.4.803:=2))'
        . "(!(memberOf=CN=GG_Comptes_Service,OU=Globaux,OU=Groupe,OU=EpitaCorp,$BASE)))",
    'login_field'          => 'samaccountname',
    'sync_field'           => 'objectguid',
    'use_tls'              => 0,
    'group_field'          => 'memberof',
    'group_search_type'    => 0,
    'email1_field'         => 'mail',
    'realname_field'       => 'sn',
    'firstname_field'      => 'givenname',
    'phone_field'          => 'telephonenumber',
    'mobile_field'         => 'mobile',
    'title_field'          => 'title',
    'comment_field'        => 'description',
    'use_dn'               => 1,
    'deref_option'         => 0,
    'pagesize'             => 1000,
    'can_support_pagesize' => 1,
    'ldap_maxlimit'        => 0,
    'timeout'              => 10,
    'inventory_domain'     => 'epitacorp.local',
    'is_default'           => 1,
    'is_active'            => 1,
    'comment'              => 'Compte de lecture svc-glpi (OU Comptes-Service). Certificat LDAPS émis par CORE-PKI-01.',
]);
ensure('AuthLdapReplicate', ['authldaps_id' => $ldap_id, 'host' => 'ldaps://core-ad-02.epitacorp.local'], [
    'name' => 'CORE-AD-02', 'port' => 636, 'timeout' => 5,
]);

echo "4. Groupes GLPI\n";
$g_support = ensure('Group', ['name' => 'Support informatique', 'entities_id' => 0], [
    'is_recursive' => 1, 'is_assign' => 1, 'is_requester' => 0, 'is_watcher' => 1, 'is_notify' => 1,
    'is_manager' => 1, 'is_usergroup' => 1, 'is_itemgroup' => 1,
    'comment' => 'Techniciens (groupe AD APP_GLPI_Techniciens, appartenance dynamique). Reçoit les tickets par défaut.',
]);

echo "5. Règles d'habilitation (profils selon les groupes AD)\n";
$re = fn(string $cn) => '/^cn=' . strtolower($cn) . ',/i';
ensureRule('RuleRight', 'AD - APP_GLPI_Techniciens : Technicien', ['match' => 'AND', 'ranking' => 1,
    'description' => 'Groupe AD APP_GLPI_Techniciens → profil Technicien + groupe Support informatique'],
    [['LDAP_SERVER', Rule::PATTERN_IS, $ldap_id], ['memberof', Rule::REGEX_MATCH, $re('APP_GLPI_Techniciens')]],
    [['assign', 'entities_id', 0], ['assign', 'profiles_id', 6], ['assign', 'is_recursive', 1],
     ['assign', 'specific_groups_id', $g_support], ['assign', 'groups_id', $g_support]]);
ensureRule('RuleRight', 'AD - APP_GLPI_Admins : Super-Admin', ['match' => 'AND', 'ranking' => 2,
    'description' => 'Groupe AD APP_GLPI_Admins (comptes adm-*) → profil Super-Admin'],
    [['LDAP_SERVER', Rule::PATTERN_IS, $ldap_id], ['memberof', Rule::REGEX_MATCH, $re('APP_GLPI_Admins')]],
    [['assign', 'entities_id', 0], ['assign', 'profiles_id', 4], ['assign', 'is_recursive', 1]]);
ensureRule('RuleRight', 'AD - Tous les employés : Self-Service', ['match' => 'AND', 'ranking' => 3,
    'description' => 'Tout compte AD → profil Self-Service (créer et suivre ses tickets, voir son matériel)'],
    [['LDAP_SERVER', Rule::PATTERN_IS, $ldap_id]],
    [['assign', 'entities_id', 0], ['assign', 'profiles_id', 1], ['assign', 'is_recursive', 0]]);

echo "6. Catégories de tickets\n";
$cats = [
    'Matériel'             => ['Poste de travail', 'Écran / périphérique', 'Imprimante', 'Téléphone'],
    'Logiciel'             => ['Bureautique', 'ERP Odoo', 'Messagerie (mail)', 'Messagerie instantanée (chat)', 'Intranet', 'Assistant IA'],
    'Comptes et accès'     => ['Mot de passe / déverrouillage', 'Création / départ', 'Droits sur un partage', 'Accès à une application'],
    'Réseau'               => ['Accès Internet', 'VPN / télétravail', 'Partage de fichiers'],
    'Sécurité'             => ['Courriel suspect / hameçonnage', 'Poste compromis'],
    'Demande de matériel'  => [],
    'Demande de logiciel'  => [],
];
foreach ($cats as $parent => $children) {
    $common = ['groups_id' => $g_support, 'is_helpdeskvisible' => 1, 'is_incident' => 1, 'is_request' => 1,
               'is_problem' => 1, 'is_change' => 1, 'is_recursive' => 1];
    $pid = ensure('ITILCategory', ['name' => $parent, 'itilcategories_id' => 0, 'entities_id' => 0], $common);
    foreach ($children as $child) {
        ensure('ITILCategory', ['name' => $child, 'itilcategories_id' => $pid, 'entities_id' => 0], $common);
    }
}

echo "7. Niveaux de service (calendrier ouvré lun-ven 8h-20h)\n";
$slm = ensure('SLM', ['name' => 'Support standard', 'entities_id' => 0], ['calendars_id' => 1, 'is_recursive' => 1,
    'comment' => 'Prise en charge 4 h ouvrées, résolution 2 jours ouvrés']);
$tto = ensure('SLA', ['name' => 'Prise en charge 4 h', 'slms_id' => $slm], ['type' => SLM::TTO, 'number_time' => 4,
    'definition_time' => 'hour', 'calendars_id' => 1, 'entities_id' => 0, 'is_recursive' => 1]);
$ttr = ensure('SLA', ['name' => 'Résolution 2 jours', 'slms_id' => $slm], ['type' => SLM::TTR, 'number_time' => 2,
    'definition_time' => 'day', 'end_of_working_day' => 1, 'calendars_id' => 1, 'entities_id' => 0, 'is_recursive' => 1]);

echo "8. Règles métier des tickets\n";
ensureRule('RuleTicket', 'Ticket sans groupe : Support informatique', ['match' => 'AND', 'condition' => RuleTicket::ONADD,
    'ranking' => 1, 'description' => 'Tout ticket créé sans groupe technicien est assigné au Support informatique'],
    [['_groups_id_assign', Rule::PATTERN_DOES_NOT_EXISTS, 0]],
    [['assign', '_groups_id_assign', $g_support]]);
ensureRule('RuleTicket', 'SLA Support standard', ['match' => 'AND', 'condition' => RuleTicket::ONADD, 'ranking' => 2,
    'description' => 'Applique le SLM Support standard à tous les tickets'],
    [['entities_id', Rule::PATTERN_IS, 0]],
    [['assign', 'slas_id_tto', $tto], ['assign', 'slas_id_ttr', $ttr]]);

echo "9. Collecteur de courriels ($SUPPORT)\n";
ensure('MailCollector', ['name' => $SUPPORT], [
    'host'                 => '{mail.epitacorp.local:993/imap/ssl/validate-cert}INBOX',
    'login'                => $SUPPORT,
    'passwd'               => env('SUPPORT_MAILBOX_PASSWORD'),
    'accepted'             => 'Traites',
    'refused'              => 'Refuses',
    'is_active'            => 1,
    'use_mail_date'        => 0,
    'requester_field'      => 0,
    'add_cc_to_observer'   => 1,
    'collect_only_unread'  => 0,
    'filesize_max'         => 10485760,
    'comment'              => 'Un courriel à helpdesk@epitacorp.fr ouvre un ticket ; les réponses aux notifications sont ajoutées en suivi.',
]);

echo "10. Inventaire natif (agents GLPI, authentification Basic)\n";
$conf = new \Glpi\Inventory\Conf();
$values = \Glpi\Inventory\Conf::getDefaults();
$values['enabled_inventory']   = 1;
$values['auth_required']       = \Glpi\Inventory\Conf::BASIC_AUTH;
$values['basic_auth_login']    = 'glpi-agent';
$values['basic_auth_password'] = env('INVENTORY_BASIC_PASSWORD');
$conf->saveConf($values);

echo "11. Actions automatiques en mode CLI (cron système /etc/cron.d/glpi)\n";
$DB->update('glpi_crontasks', ['mode' => CronTask::MODE_EXTERNAL], ['state' => 1]);

echo "12. Notifications de tickets : groupe en charge, pas de copie à l'administrateur (= boîte collectée)\n";
foreach (['new' => true, 'add_followup' => true, 'solved' => false] as $event => $notify_group) {
    $n = new Notification();
    if (!$n->getFromDBByCrit(['itemtype' => 'Ticket', 'event' => $event, 'is_recursive' => 1, 'entities_id' => 0])
        && !$n->getFromDBByCrit(['itemtype' => 'Ticket', 'event' => $event])) {
        continue;
    }
    $t = new NotificationTarget();
    $t->deleteByCriteria(['notifications_id' => $n->getID(), 'type' => Notification::USER_TYPE,
        'items_id' => Notification::GLOBAL_ADMINISTRATOR]);
    if ($notify_group && !$t->getFromDBByCrit(['notifications_id' => $n->getID(), 'type' => Notification::USER_TYPE,
        'items_id' => Notification::ASSIGN_GROUP])) {
        $t->add(['notifications_id' => $n->getID(), 'type' => Notification::USER_TYPE, 'items_id' => Notification::ASSIGN_GROUP]);
    }
}

echo "OK\n";
