# Thèmes EpitaCorp des applications

Chaque application garde son fonctionnement d'origine : seuls le logo, les couleurs, les polices et quelques textes changent. Les sources de la charte (logo, couleurs, polices, animation) sont dans [`../branding/`](../branding/).

| Application | Dossier | Installation sur le serveur | Prise en compte |
|---|---|---|---|
| Connexion unique (Keycloak 26) | `keycloak/epitacorp/` | `/opt/keycloak/themes/epitacorp/`, volume en lecture seule dans `docker-compose.yml` ; royaume : `loginTheme=epitacorp` | `docker compose up -d keycloak` |
| Bastion (Guacamole 1.6) | `guacamole/` | archive `zz-epitacorp.jar` (voir ci-dessous) dans `guacamole-home/extensions/` | redémarrer le conteneur `guacamole` |
| Messagerie web (Roundcube, skin Elastic) | `roundcube/epitacorp/` | `/var/lib/roundcube/plugins/epitacorp/` + lignes de `roundcube/epitacorp.inc.php.extrait` | immédiat |
| Messagerie instantanée (Element) | `element/` | `config.json` → `/opt/matrix/element/config.json` ; `element/epitacorp/` → `/var/www/chat/epitacorp/` (servi en `/epitacorp/` par nginx) | redémarrer le conteneur `element` |
| Coffre-fort (Vaultwarden) | `vaultwarden/` | `data/templates/scss/user.vaultwarden.scss.hbs` | `docker compose restart` |
| Support (GLPI) | `glpi/` | Administration → Entités → entité racine → Personnalisation de l'interface → CSS | immédiat |
| Supervision (Zabbix 7.0) | `zabbix/` | `brand.conf.php` → `/usr/share/zabbix/local/conf/` ; logos → `/usr/share/zabbix/local/epitacorp/` | immédiat |
| Page d'état (Uptime Kuma) | `uptime-kuma/` | page « services » → Modifier → CSS personnalisé ; polices dans `upload/` | immédiat |
| ERP (Odoo 19) | `odoo/` | Paramètres → Sociétés → société n°1 : nom « EpitaCorp », logo, couleurs des documents #3B4FB8 / #7B62F0 | immédiat |
| Forge Git (GitLab CE) | `gitlab/` | Admin → Paramètres → Apparence : titre, logo d'en-tête et icône | immédiat |

## Construire l'extension Guacamole

```bash
cd themes/guacamole
zip -qr -X zz-epitacorp.jar guac-manifest.json epitacorp.css epitacorp.js epitacorp-orbite.js fonts images translations
```

Le préfixe `zz-` fait charger l'extension en dernier, après l'authentification LDAP et TOTP.

## Points d'attention

- **Keycloak** garde les ressources du thème en cache dans les navigateurs. Les fichiers portent un numéro de version (`epitacorp-v1.css`, `epitacorp-v1.js`), à augmenter à chaque modification, dans `theme.properties` aussi.
- **Fichiers de messages Keycloak** : une apostrophe s'écrit `''` (format Java `MessageFormat`).
- **Vaultwarden 2026.x** utilise l'échelle de couleurs `--color-brand-*`. Les anciennes variables `--color-primary-*` ne suffisent plus.
- **Langue** : toutes les interfaces démarrent en français. L'anglais reste disponible : boutons FR / EN sur la connexion et l'intranet, préférences de chaque application ailleurs.
- **Tests** : chaque thème a été vérifié dans un conteneur local de la même version que la production (Keycloak 26.0, Guacamole 1.6.0, Vaultwarden 1.37.5, Element 1.12.36, Roundcube).
