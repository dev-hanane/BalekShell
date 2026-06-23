#!/usr/bin/env bash
# ============================================================
#  test_scenarios.sh — 3 scénarios de test pour BalekShell
#  Usage : ./test_scenarios.sh
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BALEKSHELL="${SCRIPT_DIR}/balekshell"

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
NC='\033[0m'

# Compteurs
PASS=0
FAIL=0

# ── Utilitaires ─────────────────────────────────────────────
separateur() {
    echo -e "\n${CYAN}════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}  $1${NC}"
    echo -e "${CYAN}════════════════════════════════════════════════${NC}\n"
}

run_test() {
    local description="$1"
    local commande="$2"
    local attendu="$3"      # "success" ou "error"

    echo -e "${BOLD}Test :${NC} $description"
    echo -e "${YELLOW}Commande :${NC} $commande"

    local t_start t_end duree
    t_start=$(date +%s%N)

    eval "$commande" > /tmp/bs_test_out.txt 2>&1
    local code=$?

    t_end=$(date +%s%N)
    duree=$(( (t_end - t_start) / 1000000 ))

    if [[ "$attendu" == "success" && $code -eq 0 ]] || \
       [[ "$attendu" == "error"   && $code -ne 0 ]]; then
        echo -e "${GREEN}[PASS]${NC} Code retour : $code — Durée : ${duree}ms"
        PASS=$((PASS + 1))
    else
        echo -e "${RED}[FAIL]${NC} Code retour : $code — Durée : ${duree}ms"
        echo -e "       Sortie : $(head -3 /tmp/bs_test_out.txt)"
        FAIL=$((FAIL + 1))
    fi
    echo ""
}

measure() {
    local label="$1"
    local commande="$2"

    local t_start t_end duree
    t_start=$(date +%s%N)
    eval "$commande" > /dev/null 2>&1
    t_end=$(date +%s%N)
    duree=$(( (t_end - t_start) / 1000000 ))
    echo -e "  ${CYAN}${label}${NC} : ${duree}ms"
}

# ============================================================
#  SCÉNARIO 1 — LÉGER
#  Commandes simples, peu de données
# ============================================================
separateur "SCÉNARIO 1 — LÉGER (commandes simples)"

echo -e "Description : commandes basiques sans risque\n"

run_test "Affichage aide -h" \
    "$BALEKSHELL -h" "success"

run_test "Commande ls simple" \
    "$BALEKSHELL 'ls'" "success"

run_test "Commande pwd" \
    "$BALEKSHELL 'pwd'" "success"

run_test "Option inconnue → erreur 100" \
    "$BALEKSHELL -z 'ls'" "error"

run_test "Sans paramètre → erreur 101" \
    "$BALEKSHELL" "error"

echo -e "${BOLD}Comparaison des modes (scénario léger — ls) :${NC}"
measure "Normal " "$BALEKSHELL 'ls'"
measure "Fork   " "$BALEKSHELL -f 'ls'"
measure "Thread " "$BALEKSHELL -t 'ls'"
measure "Subshell" "$BALEKSHELL -s 'ls'"

# ============================================================
#  SCÉNARIO 2 — MOYEN
#  Détection de commandes dangereuses + pipes + redirections
# ============================================================
separateur "SCÉNARIO 2 — MOYEN (détection + pipes)"

echo -e "Description : commandes avec risques et pipes\n"

# Simule une réponse "non" automatiquement
run_test "Détection rm -rf → annulé" \
    "echo 'non' | $BALEKSHELL 'rm -rf /tmp/inexistant'" "success"

run_test "Détection chmod 777" \
    "echo 'non' | $BALEKSHELL 'chmod 777 /tmp'" "success"

run_test "Détection kill -9" \
    "echo 'non' | $BALEKSHELL 'kill -9 1'" "success"

run_test "Commande avec pipe : ls | grep sh" \
    "$BALEKSHELL 'ls | grep sh'" "success"

run_test "Log dans répertoire custom -l" \
    "$BALEKSHELL -l /tmp/balekshell_test 'echo test log'" "success"

echo -e "${BOLD}Comparaison des modes (scénario moyen — find /tmp) :${NC}"
measure "Normal " "$BALEKSHELL 'find /tmp -maxdepth 1 -type f'"
measure "Fork   " "$BALEKSHELL -f 'find /tmp -maxdepth 1 -type f'"
measure "Thread " "$BALEKSHELL -t 'find /tmp -maxdepth 1 -type f'"
measure "Subshell" "$BALEKSHELL -s 'find /tmp -maxdepth 1 -type f'"

# ============================================================
#  SCÉNARIO 3 — LOURD
#  Traitement intensif — grep récursif, wc, compression
# ============================================================
separateur "SCÉNARIO 3 — LOURD (traitement intensif)"

echo -e "Description : commandes gourmandes en ressources\n"

# Prépare un fichier de test volumineux
python3 -c "
for i in range(50000):
    print(f'ligne {i} : test balekshell performance grep awk sed')
" > /tmp/balekshell_bigfile.txt 2>/dev/null

run_test "grep sur gros fichier (normal)" \
    "$BALEKSHELL 'grep -c balekshell /tmp/balekshell_bigfile.txt'" "success"

run_test "wc -l sur gros fichier" \
    "$BALEKSHELL 'wc -l /tmp/balekshell_bigfile.txt'" "success"

run_test "awk sur gros fichier" \
    "$BALEKSHELL \"awk 'END{print NR}' /tmp/balekshell_bigfile.txt\"" "success"

echo -e "${BOLD}Comparaison des modes (scénario lourd — grep sur 50 000 lignes) :${NC}"
measure "Normal " "$BALEKSHELL 'grep -c balekshell /tmp/balekshell_bigfile.txt'"
measure "Fork   " "$BALEKSHELL -f 'grep -c balekshell /tmp/balekshell_bigfile.txt'"
measure "Thread " "$BALEKSHELL -t 'grep -c balekshell /tmp/balekshell_bigfile.txt'"
measure "Subshell" "$BALEKSHELL -s 'grep -c balekshell /tmp/balekshell_bigfile.txt'"

# Nettoyage
rm -f /tmp/balekshell_bigfile.txt /tmp/bs_test_out.txt

# ============================================================
#  RÉSUMÉ FINAL
# ============================================================
separateur "RÉSUMÉ DES TESTS"

TOTAL=$((PASS + FAIL))
echo -e "  Tests réussis  : ${GREEN}${PASS}/${TOTAL}${NC}"
echo -e "  Tests échoués  : ${RED}${FAIL}/${TOTAL}${NC}"
echo ""

if [[ $FAIL -eq 0 ]]; then
    echo -e "${GREEN}${BOLD}  Tous les tests sont passés !${NC}"
    exit 0
else
    echo -e "${RED}${BOLD}  $FAIL test(s) ont échoué.${NC}"
    exit 1
fi
