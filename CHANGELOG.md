# Changelog

All notable changes to these playbooks are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

---

## [1.1.0] — 2026-05-03

### Security
- `ansible.cfg`: `host_key_checking` set to `true` in all 3 projects (was `false`, MITM risk)
- `ssh-hardening`: backup of `sshd_config` created before any modification
- `ssh-hardening`: `sshd -t` validation via listen-chained handler before every reload
- `ssh-hardening`: `wait_for` added to verify SSH port is listening after config change
- `ssh-hardening`: `ss` command syntax fixed (`sport = :PORT` → `grep ':PORT'`)
- `firewall-management`: host_vars port list renamed to `firewall_allowed_ports_extra` to prevent group_vars being silently overridden

### Added
- `defaults/main.yml` in each role (explicit defaults, all variables overridable)
- `requirements.yml` in each project (declares `ansible.posix` and `community.general`)
- `assert_vars.yml` in each role (validates required variables at play start)
- `loop_control: label` on every loop (clean task output instead of raw dicts)
- `reboot system` handler in `cis_level1` triggered after GRUB changes
- `flush_handlers` task in `firewall-management/site.yml` before post_tasks
- `cis_audit_only` and `cis_skip_tasks` variables for non-destructive audit runs
- CIS domain tags on every task (`--tags filesystem`, `--tags network`, etc.)
- `.ansible-lint` with `profile: production` at project root
- `.gitignore` excluding logs, vault files, SSH keys, and editor artifacts
- `README.md` with usage, prerequisites, and tag reference

### Improved
- `auditd.conf.j2`: added `log_format`, `log_group`, `write_logs`, `flush`, `space_left`, `disk_full_action`
- `pwquality.conf.j2`: added `minclass`, `maxrepeat`, `maxsequence`, `usercheck`, `gecoscheck`, `dictcheck`
- `audit.rules.j2`: added rules for SSH config, cron, network config, and firewalld changes
- `find /` in `6_system.yml`: added `-mount` and `-not -path '/run/*'` to avoid virtual filesystems
- `ansible.cfg`: added `log_path = ./ansible.log` for execution traceability

---

## [1.0.0] — 2026-04-01

### Added
- Initial release of `ssh-hardening` role (OpenSSH hardening for RHEL/CentOS 8/9)
- Initial release of `firewall-management` role (data-driven firewalld management)
- Initial release of `cis-benchmark-level1` role (CIS Benchmark Level 1 for RHEL/CentOS)
