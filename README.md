# Ansible Security Playbooks

![Ansible](https://img.shields.io/badge/Ansible-%3E%3D2.14-red?logo=ansible)
![Platform](https://img.shields.io/badge/Platform-RHEL%20%7C%20CentOS%208%2F9-blue?logo=redhat)
![License](https://img.shields.io/badge/License-MIT-green)

Collection de trois playbooks Ansible orientés sécurité pour durcir des serveurs Linux RHEL/CentOS 8 et 9.
Chaque playbook est autonome, suit les standards CIS et peut être déployé indépendamment.
Conçu pour être audit-friendly : dry-run natif, tags granulaires, logs d'exécution automatiques.

---

## Table of Contents

1. [Projects](#projects)
2. [Requirements](#requirements)
3. [Quick Start](#quick-start)
4. [Inventory Structure](#inventory-structure)
5. [Repository Structure](#repository-structure)
6. [Key Variables](#key-variables)
7. [Tags Reference](#tags-reference)
8. [Idempotency](#idempotency)
9. [Security Decisions](#security-decisions)
10. [Author](#author)

---

## Projects

| Project | Role | Standard couvert | Description |
|---|---|---|---|
| `ssh-hardening` | `ssh_hardening` | CIS 5.2 (SSH Server) | Durcit OpenSSH : port custom, algorithmes modernes, interdiction root login, banner légal, SELinux + firewalld |
| `firewall-management` | `firewall` | CIS 3.5 (Firewall) | Gestion data-driven de firewalld : zones, services, ports, rich rules IP, NAT/masquerading |
| `cis-benchmark-level1` | `cis_level1` | CIS Benchmark Level 1 (6 sections) | Applique les 6 domaines CIS L1 : filesystem, services, réseau, logging, contrôle d'accès, système |

---

## Requirements

| Composant | Version minimale |
|---|---|
| Ansible Core | 2.14 |
| Python (control node) | 3.9 |
| OS cible | RHEL / CentOS 8 ou 9 |
| Collection `ansible.posix` | 1.5.0 |
| Collection `community.general` | 7.0.0 |

**Prérequis sur les hôtes cibles :**
- Utilisateur `ansible` avec accès SSH par clé
- Sudo sans mot de passe (`NOPASSWD: ALL` dans `/etc/sudoers`)
- `python3` installé

> **Secrets :** les variables sensibles (mots de passe, clés, tokens) doivent être chiffrées via `ansible-vault` avant tout déploiement en production.
> ```bash
> # Chiffrer un fichier de variables
> ansible-vault encrypt group_vars/prod.yml
>
> # Lancer un playbook avec un fichier chiffré
> ansible-playbook site.yml -l prod --ask-vault-pass
> # ou avec un fichier de mot de passe vault
> ansible-playbook site.yml -l prod --vault-password-file ~/.vault_pass
> ```

**Installer les collections (à exécuter une fois par projet) :**

```bash
# ssh-hardening
cd ssh-hardening && ansible-galaxy collection install -r requirements.yml

# firewall-management
cd firewall-management && ansible-galaxy collection install -r requirements.yml

# cis-benchmark-level1
cd cis-benchmark-level1 && ansible-galaxy collection install -r requirements.yml
```

---

## Quick Start

```bash
# 1. Cloner le repo
git clone https://github.com/noussairfennani/ansible-security-playbooks.git
cd ansible-security-playbooks
```

### SSH Hardening

```bash
cd ssh-hardening

# Vérifier la syntaxe
ansible-playbook --syntax-check site.yml

# Dry-run (aucun changement appliqué)
ansible-playbook -C site.yml

# Déployer
ansible-playbook site.yml

# Vérifier uniquement (post-deploy)
ansible-playbook site.yml --tags verify
```

### Firewall Management

```bash
cd firewall-management

# Dry-run
ansible-playbook -C site.yml

# Déployer complet
ansible-playbook site.yml

# Appliquer uniquement les ports
ansible-playbook site.yml --tags ports

# Appliquer uniquement les rich rules
ansible-playbook site.yml --tags richrules
```

### CIS Benchmark Level 1

```bash
cd cis-benchmark-level1

# Audit uniquement (aucune modification — rapport seul)
ansible-playbook site.yml -e cis_audit_only=true

# Déployer tous les domaines
ansible-playbook site.yml

# Déployer un domaine précis
ansible-playbook site.yml --tags filesystem
ansible-playbook site.yml --tags network
ansible-playbook site.yml --tags logging

# Ignorer les tâches GRUB/reboot
ansible-playbook site.yml -e '{"cis_skip_tasks": ["grub", "reboot"]}'

# Lint
ansible-lint site.yml
```

---

## Inventory Structure

Chaque projet découpe les hôtes en trois environnements. Les variables spécifiques à chaque environnement sont dans `group_vars/<env>.yml` et surchargent les valeurs de `group_vars/all.yml`.

### ssh-hardening & cis-benchmark-level1

| Groupe | Hôtes | IPs | Particularités |
|---|---|---|---|
| `dev` | dev-srv-01/02 | 10.0.1.10–11 | Port SSH 22, log INFO, checks CIS assouplis |
| `staging` | stg-srv-01 | 10.0.2.10 | Port SSH 2222, log VERBOSE, config intermédiaire |
| `prod` | prod-srv-01/02/03 | 10.0.3.10–12 | Port SSH 2222, `max_auth_tries=2`, timeouts stricts |

### firewall-management

| Groupe | Hôtes | IPs | Particularités |
|---|---|---|---|
| `dev_webservers` | dev-web-01/02 | 10.0.1.20–21 | Ports debug ouverts (9229, 5005), log désactivé |
| `dev_dbservers` | dev-db-01 | 10.0.1.30 | — |
| `stg_webservers` | stg-web-01 | 10.0.2.20 | Log unicast |
| `prod_webservers` | prod-web-01/02/03 | 10.0.3.20–22 | Log all, aucun port debug |
| `prod_dbservers` | prod-db-01/02 | 10.0.3.30–31 | — |

### Cibler un environnement spécifique

```bash
# Déployer uniquement sur dev
ansible-playbook site.yml -l dev

# Déployer uniquement sur les webservers de prod
ansible-playbook site.yml -l prod_webservers

# Dry-run sur staging avant mise en prod
ansible-playbook -C site.yml -l staging

# Vérification post-déploiement sur prod
ansible-playbook verify.yml -l prod
```

---

## Repository Structure

```
PLAYBOOKS/
├── .ansible-lint                          # Règles lint (profile: production)
├── .gitignore                             # Exclut logs, vault, clés SSH
├── CHANGELOG.md                           # Historique des versions
├── README.md
├── scripts/
│   └── check_idempotency.sh              # Vérifie 0 changement au 2ème run
│
├── ssh-hardening/
│   ├── ansible.cfg                        # host_key_checking=true, log_path
│   ├── requirements.yml                   # ansible.posix, community.general
│   ├── site.yml                           # Playbook principal
│   ├── verify.yml                         # Vérification standalone (aucune modif)
│   ├── inventory/
│   │   └── hosts                          # [dev], [staging], [prod] → [hardened_servers]
│   ├── group_vars/
│   │   ├── all.yml                        # Variables SSH globales
│   │   ├── dev.yml                        # Port 22, log INFO, timeout souple
│   │   ├── staging.yml                    # Port 2222, log VERBOSE
│   │   └── prod.yml                       # Port 2222, max_auth_tries=2, strict
│   └── roles/ssh_hardening/
│       ├── defaults/main.yml              # Valeurs par défaut surchargeables
│       ├── vars/main.yml                  # Variables internes (_ssh_host_keys...)
│       ├── meta/main.yml                  # Galaxy info, author, platforms
│       ├── files/
│       │   └── sshd_banner.txt            # Banner légal affiché à la connexion
│       ├── templates/
│       │   └── sshd_config.j2             # Config SSH complète (Jinja2)
│       ├── handlers/
│       │   └── main.yml                   # sshd -t (validate) + reload/restart
│       └── tasks/
│           ├── assert_vars.yml            # Validation des variables requises
│           └── main.yml                   # Install, backup, deploy, SELinux, firewall
│
├── firewall-management/
│   ├── ansible.cfg
│   ├── requirements.yml                   # ansible.posix
│   ├── site.yml
│   ├── verify.yml                         # Vérification standalone
│   ├── inventory/
│   │   └── hosts                          # [dev/stg/prod_webservers], [dev/stg/prod_dbservers]
│   ├── group_vars/
│   │   ├── all.yml                        # Zones, services, rich rules, NAT
│   │   ├── dev.yml                        # Ports debug, log off
│   │   ├── staging.yml                    # Log unicast
│   │   └── prod.yml                       # Log all, aucun port debug
│   ├── host_vars/
│   │   └── webserver1.example.com.yml     # firewall_allowed_ports_extra (merge)
│   └── roles/firewall/
│       ├── defaults/main.yml
│       ├── vars/main.yml
│       ├── meta/main.yml
│       ├── handlers/
│       │   └── main.yml                   # reload / restart firewalld
│       └── tasks/
│           ├── assert_vars.yml
│           ├── main.yml                   # Orchestration + import_tasks
│           ├── zones.yml                  # Interface → zone, masquerading
│           ├── services.yml               # Services allow/deny
│           ├── ports.yml                  # Ports TCP/UDP (group + host merged)
│           └── rich_rules.yml             # Règles IP source/destination
│
└── cis-benchmark-level1/
    ├── ansible.cfg
    ├── requirements.yml                   # ansible.posix, community.general
    ├── site.yml
    ├── verify.yml                         # Vérification standalone
    ├── inventory/
    │   └── hosts                          # [dev], [staging], [prod] → [cis_targets]
    ├── group_vars/
    │   ├── all.yml                        # Toutes les variables CIS globales
    │   ├── dev.yml                        # httpd/avahi autorisés, timeout souple
    │   ├── staging.yml                    # Config intermédiaire
    │   └── prod.yml                       # Conformité CIS maximale
    └── roles/cis_level1/
        ├── defaults/main.yml              # Valeurs par défaut + cis_audit_only
        ├── vars/main.yml                  # Chemins internes (_cis_sysctl_file...)
        ├── meta/main.yml
        ├── handlers/
        │   └── main.yml                   # restart auditd, rsyslog, grub, reboot
        ├── templates/
        │   ├── auditd.conf.j2             # Config auditd (log_format, flush...)
        │   ├── audit.rules.j2             # Règles d'audit (time, identity, sudo...)
        │   └── pwquality.conf.j2          # Politique mots de passe PAM
        └── tasks/
            ├── assert_vars.yml
            ├── main.yml                   # Import des 6 sections
            ├── 1_filesystem.yml           # Modules noyau, /tmp, sticky bit (idempotent)
            ├── 2_services.yml             # Suppression services inutiles
            ├── 3_network.yml              # sysctl IPv4/IPv6
            ├── 4_logging.yml              # auditd, rsyslog, logrotate, GRUB
            ├── 5_access_control.yml       # PAM, password aging, umask, TMOUT
            └── 6_system.yml              # Permissions fichiers, UID 0, world-writable
```

---

## Key Variables

### ssh-hardening — `group_vars/all.yml`

| Variable | Défaut | Description |
|---|---|---|
| `ssh_port` | `2222` | Port d'écoute SSH (non-standard pour réduire le scan automatisé) |
| `ssh_permit_root_login` | `no` | Interdire le login root direct |
| `ssh_password_authentication` | `no` | Authentification par clé uniquement |
| `ssh_allowed_users` | `[ansible, devops]` | Liste blanche des utilisateurs SSH autorisés |
| `ssh_max_auth_tries` | `3` | Tentatives max avant déconnexion |
| `ssh_client_alive_interval` | `300` | Timeout inactivité (secondes) |
| `ssh_log_level` | `VERBOSE` | Niveau de log SSH pour traçabilité |
| `ssh_ciphers` | `chacha20-poly1305, aes256-gcm...` | Algorithmes de chiffrement modernes uniquement |
| `ssh_kex_algorithms` | `curve25519-sha256...` | Échanges de clés modernes (Diffie-Hellman) |

### firewall-management — `group_vars/all.yml`

| Variable | Défaut | Description |
|---|---|---|
| `firewall_default_zone` | `public` | Zone firewalld appliquée par défaut |
| `firewall_log_denied` | `all` | Logger les paquets refusés |
| `firewall_allowed_services` | `[ssh, http, https]` | Services ouverts sur tous les hôtes |
| `firewall_allowed_ports` | `[8080/tcp, 8443/tcp]` | Ports ouverts sur tous les hôtes |
| `firewall_allowed_ports_extra` | `[]` | Ports supplémentaires par hôte (dans `host_vars`) |
| `firewall_rich_rules` | `[...]` | Règles avancées avec filtrage par IP source |
| `firewall_zone_interfaces` | `[eth0→public, eth1→internal]` | Assignation interface → zone |

### cis-benchmark-level1 — `group_vars/all.yml`

| Variable | Défaut | Description |
|---|---|---|
| `cis_audit_only` | `false` | `true` = rapport sans appliquer de changement |
| `cis_skip_tasks` | `[]` | Tags à ignorer (ex. `["grub", "reboot"]`) |
| `cis_password_min_length` | `14` | Longueur minimale du mot de passe (CIS >= 14) |
| `cis_password_max_days` | `90` | Durée de vie maximale du mot de passe |
| `cis_lockout_attempts` | `5` | Tentatives avant verrouillage du compte |
| `cis_lockout_unlock_time` | `900` | Durée de verrouillage en secondes (15 min) |
| `cis_shell_timeout` | `900` | Déconnexion automatique après inactivité (TMOUT) |
| `cis_audit_backlog_limit` | `8192` | Buffer d'événements auditd au boot |
| `cis_audit_max_log_file` | `32` | Taille max d'un fichier de log audit (Mo) |
| `cis_ipv6_disable` | `false` | Désactiver IPv6 si non utilisé |

---

## Tags Reference

### ssh-hardening

| Tag | Commande | Effet |
|---|---|---|
| `packages` | `--tags packages` | Installer openssh-server |
| `config` | `--tags config` | Déployer sshd_config (backup + validate + deploy) |
| `firewall` | `--tags firewall` | Ouvrir le port SSH dans firewalld |
| `selinux` | `--tags selinux` | Étiqueter le port SSH dans SELinux |
| `verify` | `--tags verify` | Vérifier que sshd tourne sur le bon port |

### firewall-management

| Tag | Commande | Effet |
|---|---|---|
| `zones` | `--tags zones` | Assigner interfaces aux zones + NAT |
| `services` | `--tags services` | Configurer services autorisés/refusés |
| `ports` | `--tags ports` | Ouvrir/fermer ports TCP/UDP |
| `richrules` | `--tags richrules` | Appliquer les règles IP avancées |

### cis-benchmark-level1

| Tag | Commande | Section CIS |
|---|---|---|
| `filesystem` | `--tags filesystem` | 1 — Désactiver modules noyau inutiles, sécuriser /tmp |
| `services` | `--tags services` | 2 — Supprimer packages et services dangereux |
| `network` | `--tags network` | 3 — Durcissement sysctl IPv4/IPv6 |
| `logging` | `--tags logging` | 4 — auditd, règles d'audit, rsyslog, GRUB |
| `access` | `--tags access` | 5 — PAM, politique mots de passe, TMOUT, su |
| `system` | `--tags system` | 6 — Permissions fichiers critiques, scan world-writable |

**Exemples combinés :**

```bash
# Seulement le réseau et le logging
ansible-playbook site.yml --tags "network,logging"

# Tout sauf le reboot
ansible-playbook site.yml --skip-tags reboot

# Audit uniquement sur le contrôle d'accès
ansible-playbook site.yml --tags access -e cis_audit_only=true
```

---

## Idempotency

Un playbook idempotent produit **zéro changement** lorsqu'il est exécuté une deuxième fois sur un système déjà configuré. C'est une propriété fondamentale : elle garantit que relancer le playbook en CI ou après un incident ne modifie pas un état déjà conforme.

### Ce qui garantit l'idempotence dans ce projet

| Mécanisme | Exemples |
|---|---|
| Modules état-based | `ansible.builtin.service`, `ansible.builtin.file`, `ansible.posix.sysctl`, `ansible.posix.firewalld` — n'agissent que si l'état diffère |
| `lineinfile` avec regexp | Modifie une ligne seulement si elle ne correspond pas déjà |
| `ansible.builtin.template` avec `validate:` | Déploie seulement si le contenu a changé |
| `ansible.builtin.find` + `ansible.builtin.file` | Remplacement du `shell + chmod` pour le sticky bit (CIS 1.1.21) |
| Handlers déclenchés uniquement sur `changed` | `reload sshd`, `reload firewalld` ne s'exécutent que si une tâche a changé |

### Vérifier l'idempotence

**Script automatique** (compare les deux runs, échoue si `changed > 0` au 2ème) :

```bash
# Syntaxe
./scripts/check_idempotency.sh <projet> [args ansible]

# Exemples
./scripts/check_idempotency.sh ssh-hardening -l dev
./scripts/check_idempotency.sh firewall-management -l staging
./scripts/check_idempotency.sh cis-benchmark-level1 -l prod --tags network,logging
```

**Vérification manuelle** avec le playbook `verify.yml` (aucune modification, assertions uniquement) :

```bash
# ssh-hardening — sshd actif, port correct, config valide
ansible-playbook ssh-hardening/verify.yml -l prod

# firewall-management — firewalld actif, zone correcte, ports ouverts
ansible-playbook firewall-management/verify.yml -l prod

# cis-benchmark — auditd, permissions, UID 0, TMOUT
ansible-playbook cis-benchmark-level1/verify.yml -l prod
```

---

## Security Decisions

| Règle | Valeur appliquée | Raison |
|---|---|---|
| Port SSH non-standard | `2222` | Réduit le bruit des scans automatisés (shodan, bots) sur le port 22 |
| Désactivation du login root | `PermitRootLogin no` | Forcer l'usage de `sudo` : toute action root est tracée et attribuée |
| Authentification par clé uniquement | `PasswordAuthentication no` | Élimine les attaques brute-force sur mots de passe |
| Algorithmes modernes uniquement | ChaCha20, AES-GCM, curve25519 | Abandon de RC4, 3DES, DH group1/14 — vulnérables (SWEET32, Logjam) |
| Log level VERBOSE | `LogLevel VERBOSE` | Trace les fingerprints de clés — nécessaire pour détecter les tentatives MITM |
| `host_key_checking = true` | Activé | Prévient les attaques Man-in-the-Middle lors de la première connexion Ansible |
| Backup avant modification SSH | `.bak.YYYY-MM-DD` | Rollback immédiat possible si la nouvelle config casse l'accès |
| `sshd -t` avant reload | Via handler `listen:` | Valide la syntaxe avant d'appliquer — évite tout lockout SSH |
| Modules filesystem désactivés | cramfs, jffs2, hfs… | Surface d'attaque réduite : modules non utilisés = vecteurs potentiels |
| Sticky bit sur dossiers world-writable | `chmod a+t` | Empêche un utilisateur de supprimer les fichiers d'un autre dans un dossier partagé |
| `TMOUT=900 readonly` | 15 min | Session idle automatiquement fermée, non contournable (`readonly`) |
| Restriction `su` au groupe wheel | `pam_wheel.so` | `su root` réservé aux admins explicitement dans le groupe wheel |
| auditd backlog 8192 | `audit_backlog_limit=8192` | Évite la perte d'événements au boot avant qu'auditd soit actif |
| Règles d'audit immuables | `-e 2` (dernière ligne) | Le mode `immutable` empêche un attaquant de désactiver l'audit sans reboot |
| Merge `host_vars` + `group_vars` | `firewall_allowed_ports_extra` | Évite que les ports per-host écrasent silencieusement les ports globaux |
| `flush_handlers` avant post_tasks | `meta: flush_handlers` | Garantit que firewalld est rechargé avant que les vérifications s'exécutent |

---

## Author

**Noussair Fennani**
Security-oriented DevOps & System Administration

[![LinkedIn](https://img.shields.io/badge/LinkedIn-noussairfennani-blue?logo=linkedin)](https://linkedin.com/in/noussairfennani)
[![GitHub](https://img.shields.io/badge/GitHub-noussairfennani-black?logo=github)](https://github.com/noussairfennani)
