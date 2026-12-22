## METIER-GIT-01 — /etc/gitlab/gitlab.rb (root 600) — GitLab CE 19.6.3 (Omnibus)
## Après modification : gitlab-ctl reconfigure. Secret client : {{ vault_kc_client_gitlab_secret }} (gitlab_creds.txt).
external_url 'https://git.epitacorp.local'

## TLS : certificat Step-CA (CORE-PKI-01), pas de Let's Encrypt (domaine interne)
letsencrypt['enable'] = false
nginx['ssl_certificate']     = '/etc/gitlab/ssl/git.crt'
nginx['ssl_certificate_key'] = '/etc/gitlab/ssl/git.key'
nginx['redirect_http_to_https'] = true
nginx['ssl_protocols'] = 'TLSv1.2 TLSv1.3'
nginx['hsts_max_age'] = 31536000
nginx['client_max_body_size'] = '512m'
## La racine EpitaCorp est aussi dans /etc/gitlab/trusted-certs/ (Keycloak, SMTP en TLS vérifié)

gitlab_rails['time_zone'] = 'Europe/Paris'

## Git SSH : serveur intégré gitlab-sshd sur 2222 (l'OpenSSH du port 22 reste réservé à epitadmin)
gitlab_sshd['enable'] = true
gitlab_sshd['listen_address'] = '[::]:2222'
gitlab_rails['gitlab_shell_ssh_port'] = 2222

## Courriel : relais METIER-MAIL-01 (Métier est dans mynetworks), STARTTLS vérifié, sans authentification
gitlab_rails['gitlab_email_enabled'] = true
gitlab_rails['gitlab_email_from'] = 'no-reply@epitacorp.fr'
gitlab_rails['gitlab_email_display_name'] = 'Forge Git EpitaCorp'
gitlab_rails['gitlab_email_reply_to'] = 'no-reply@epitacorp.fr'
gitlab_rails['smtp_enable'] = true
gitlab_rails['smtp_address'] = 'mail.epitacorp.local'
gitlab_rails['smtp_port'] = 25
gitlab_rails['smtp_domain'] = 'epitacorp.fr'
gitlab_rails['smtp_enable_starttls_auto'] = true
gitlab_rails['smtp_tls'] = false
gitlab_rails['smtp_openssl_verify_mode'] = 'peer'

## SSO Keycloak (realm epitacorp, client confidentiel « gitlab », code flow + PKCE S256)
gitlab_rails['omniauth_enabled'] = true
gitlab_rails['omniauth_allow_single_sign_on'] = ['openid_connect']   # compte créé à la première connexion
gitlab_rails['omniauth_block_auto_created_users'] = false
gitlab_rails['omniauth_auto_link_user'] = ['openid_connect']
gitlab_rails['omniauth_sync_profile_from_provider'] = ['openid_connect']
gitlab_rails['omniauth_sync_profile_attributes'] = ['name', 'email']   # nom et adresse gérés dans l'AD
gitlab_rails['omniauth_providers'] = [
  {
    name: 'openid_connect',
    label: 'SSO EpitaCorp',
    args: {
      name: 'openid_connect',
      scope: ['openid', 'profile'],
      response_type: 'code',
      issuer: 'https://sso.epitacorp.local/realms/epitacorp',
      discovery: true,
      client_auth_method: 'query',
      uid_field: 'sub',                 # identifiant Keycloak stable (le nom d'utilisateur GitLab vient de preferred_username)
      send_scope_to_token_endpoint: 'false',
      pkce: true,
      client_options: {
        identifier: 'gitlab',
        secret: '{{ vault_kc_client_gitlab_secret }}',
        redirect_uri: 'https://git.epitacorp.local/users/auth/openid_connect/callback'
      }
    }
  }
]

## Droits par défaut
gitlab_rails['gitlab_default_can_create_group'] = false   # groupes créés par l'IT (un par service / projet)
gitlab_rails['gitlab_username_changing_enabled'] = false
gitlab_rails['usage_ping_enabled'] = false

## Sauvegardes : gitlab-backup (cron 01:00, avant PBS 01:30), 14 jours
gitlab_rails['backup_path'] = '/var/opt/gitlab/backups'
gitlab_rails['backup_keep_time'] = 1209600
gitlab_rails['backup_archive_permissions'] = 0600

## Petite instance (35 utilisateurs, 8 Go) : moins de processus, pas de Prometheus intégré (Zabbix suffit)
puma['worker_processes'] = 2
sidekiq['concurrency'] = 10
prometheus_monitoring['enable'] = false
gitlab_kas['enable'] = false
registry['enable'] = false
gitlab_pages['enable'] = false
gitlab_rails['env'] = { 'MALLOC_CONF' => 'dirty_decay_ms:1000,muzzy_decay_ms:1000' }
