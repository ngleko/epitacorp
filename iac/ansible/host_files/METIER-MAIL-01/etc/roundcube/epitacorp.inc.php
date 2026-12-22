<?php
// Messagerie web EpitaCorp (Claude 09/12/2026, charte EpitaCorp 22/12/2026)
$config['imap_host'] = 'ssl://mail.epitacorp.local:993';
$config['smtp_host'] = 'tls://mail.epitacorp.local:587';
$config['smtp_user'] = '%u';
$config['smtp_pass'] = '%p';
$config['product_name'] = 'Messagerie EpitaCorp';
$config['language'] = 'fr_FR';
$config['des_key'] = '{{ vault_roundcube_des_key_2 }}';
$config['support_url'] = 'https://glpi.epitacorp.local/';
$config['skin_logo'] = ['elastic:login' => 'plugins/epitacorp/logo-negatif.svg', 'elastic:*' => 'plugins/epitacorp/logo.svg', 'elastic:*[small]' => 'plugins/epitacorp/symbole.svg'];
$config['login_autocomplete'] = 0;
$config['session_lifetime'] = 30;
$config['ip_check'] = true;
$config['use_https'] = true;
$config['useragent'] = '';
$config['display_product_info'] = 0;
$config['plugins'] = ['archive', 'zipdownload', 'markasjunk', 'epitacorp'];
$config['imap_conn_options'] = ['ssl' => ['verify_peer' => true, 'cafile' => '/usr/local/share/ca-certificates/epitacorp-root-ca.crt']];
$config['smtp_conn_options'] = ['ssl' => ['verify_peer' => true, 'cafile' => '/usr/local/share/ca-certificates/epitacorp-root-ca.crt']];
