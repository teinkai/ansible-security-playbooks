#!/usr/bin/env bash
# check_idempotency.sh
# Vérifie qu'un playbook est idempotent : lance-le deux fois,
# échoue si le deuxième run produit des changements.
#
# Usage:
#   ./scripts/check_idempotency.sh <projet> [args ansible supplémentaires]
#
# Exemples:
#   ./scripts/check_idempotency.sh ssh-hardening
#   ./scripts/check_idempotency.sh ssh-hardening -l dev
#   ./scripts/check_idempotency.sh cis-benchmark-level1 -l staging --tags network
#   ./scripts/check_idempotency.sh firewall-management -l prod

set -euo pipefail

# ── Couleurs ─────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

PROJECT="${1:?ERREUR: Projet manquant. Usage: $0 <projet> [args]}"
shift
EXTRA_ARGS=("$@")
SITE_YML="${PROJECT}/site.yml"

if [[ ! -f "$SITE_YML" ]]; then
  echo -e "${RED}ERREUR: '$SITE_YML' introuvable.${NC}" >&2
  exit 1
fi

echo -e "${BLUE}════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Vérification d'idempotence — ${PROJECT}${NC}"
echo -e "${BLUE}════════════════════════════════════════════════════════${NC}"

# ── Run 1 : Application initiale ─────────────────────────────────────────────
echo -e "\n${YELLOW}[1/2] Premier run — application des changements...${NC}\n"
ansible-playbook "$SITE_YML" "${EXTRA_ARGS[@]}"

# ── Run 2 : Vérification idempotence ─────────────────────────────────────────
echo -e "\n${YELLOW}[2/2] Deuxième run — vérification d'idempotence...${NC}\n"
TMPFILE=$(mktemp)
ansible-playbook "$SITE_YML" "${EXTRA_ARGS[@]}" 2>&1 | tee "$TMPFILE"

# Extraire changed=N depuis les lignes de recap Ansible
# Format réel : "hostname : ok=5 changed=2 unreachable=0 failed=0 ..."
CHANGED_COUNT=$(grep -oP 'changed=\K[0-9]+' "$TMPFILE" | awk '{s+=$1} END{print s+0}')

rm -f "$TMPFILE"

echo -e "\n${BLUE}════════════════════════════════════════════════════════${NC}"

if [[ "$CHANGED_COUNT" -gt 0 ]]; then
  echo -e "${RED}ÉCHEC — Le playbook N'EST PAS idempotent.${NC}"
  echo -e "${RED}       ${CHANGED_COUNT} tâche(s) ont produit des changements au 2ème run.${NC}"
  echo -e "${YELLOW}       Vérifiez les tâches avec 'changed_when' manquant ou les modules shell/command.${NC}"
  exit 1
else
  echo -e "${GREEN}OK — Le playbook est idempotent (0 changement au 2ème run).${NC}"
fi

echo -e "${BLUE}════════════════════════════════════════════════════════${NC}\n"
