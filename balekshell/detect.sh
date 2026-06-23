#!/usr/bin/env bash
# ============================================================
#  detect.sh — Détection des commandes dangereuses
#  Appelé par balekshell via : source detect.sh
# ============================================================

# ── Tableau des alternatives sécurisées ─────────────────────
declare -A DANGEROUS_CMDS
DANGEROUS_CMDS["rm -rf"]="rm -i"
DANGEROUS_CMDS["rm -fr"]="rm -i"
DANGEROUS_CMDS["chmod 777"]="chmod 755"
DANGEROUS_CMDS["chmod -R 777"]="chmod -R 755"
DANGEROUS_CMDS["kill -9"]="kill -15"
DANGEROUS_CMDS["mkfs"]="# Formate un disque — très dangereux"
DANGEROUS_CMDS["fork bomb"]="# Bloque le système"

# ── Tableau des explications ─────────────────────────────────
declare -A DANGEROUS_REASONS
DANGEROUS_REASONS["rm -rf"]="Supprime récursivement et sans confirmation TOUS les fichiers. Irréversible."
DANGEROUS_REASONS["rm -fr"]="Supprime récursivement et sans confirmation TOUS les fichiers. Irréversible."
DANGEROUS_REASONS["chmod 777"]="Donne tous les droits (lecture/écriture/exécution) à TOUT le monde. Faille de sécurité critique."
DANGEROUS_REASONS["chmod -R 777"]="Applique chmod 777 récursivement sur tout un dossier. Expose tout le système."
DANGEROUS_REASONS["kill -9"]="Force l'arrêt brutal d'un processus sans lui laisser le temps de sauvegarder. Peut corrompre des données."
DANGEROUS_REASONS["mkfs"]="Formate complètement un disque ou une partition. Toutes les données sont perdues définitivement."
DANGEROUS_REASONS["fork bomb"]="Crée des processus à l'infini jusqu'à saturation totale du système. Nécessite un redémarrage."

# ── Couleurs ────────────────────────────────────────────────
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

# ============================================================
#  FONCTION PRINCIPALE : analyze_command
# ============================================================
analyze_command() {
    local cmd="$1"
    local is_dangerous=false
    local matched_pattern=""
    local suggestion=""
    local reason=""

    log "INFOS" "Analyse de : $cmd"

    # ── 1. Détection par tableau ─────────────────────────────
    for pattern in "${!DANGEROUS_CMDS[@]}"; do
        if echo "$cmd" | grep -qiF "$pattern"; then
            is_dangerous=true
            matched_pattern="$pattern"
            suggestion="${DANGEROUS_CMDS[$pattern]}"
            reason="${DANGEROUS_REASONS[$pattern]}"
            break
        fi
    done

    # ── 2. Détection par expressions régulières ──────────────
    if ! $is_dangerous; then
        if echo "$cmd" | grep -qE '^rm[[:space:]]+-[a-zA-Z]*r[a-zA-Z]*f'; then
            is_dangerous=true
            matched_pattern="rm récursif forcé"
            suggestion="rm -i (mode interactif)"
            reason="Supprime récursivement et sans confirmation tous les fichiers ciblés. Irréversible."
        elif echo "$cmd" | grep -qE 'chmod[[:space:]]+(0?777|0?666)'; then
            is_dangerous=true
            matched_pattern="permissions trop ouvertes"
            suggestion="chmod 755 (fichiers) ou chmod 644 (données)"
            reason="Permissions 777/666 donnent accès total à tous les utilisateurs du système. Risque de sécurité majeur."
        elif echo "$cmd" | grep -qE 'sudo[[:space:]]+su|su[[:space:]]+-?[[:space:]]*root'; then
            is_dangerous=true
            matched_pattern="passage en root complet"
            suggestion="sudo <commande> (principe du moindre privilège)"
            reason="Passer en root complet expose tout le système. Une erreur de commande peut tout détruire."
        elif echo "$cmd" | grep -qE '>[[:space:]]*/etc/'; then
            is_dangerous=true
            matched_pattern="écriture dans /etc/"
            suggestion="Sauvegarde d'abord : cp /etc/fichier /etc/fichier.bak"
            reason="/etc/ contient les fichiers de configuration critiques du système. Une mauvaise écriture peut rendre le système inutilisable."
        fi
    fi

    # ── 3. Affichage du résultat ─────────────────────────────
    if $is_dangerous; then
        echo ""
        echo -e "${RED}${BOLD}╔══════════════════════════════════════════════╗${NC}"
        echo -e "${RED}${BOLD}║         BALEK ! COMMANDE DANGEREUSE          ║${NC}"
        echo -e "${RED}${BOLD}╚══════════════════════════════════════════════╝${NC}"
        echo -e "${YELLOW}  Commande   :${NC} $cmd"
        echo -e "${YELLOW}  Risque     :${NC} $matched_pattern"
        echo -e "${RED}  Pourquoi ? :${NC} $reason"
        echo -e "${GREEN}  Suggestion :${NC} $suggestion"
        echo ""

        log "ERROR" "Commande dangereuse : $cmd — Risque : $matched_pattern"

        echo -e "${BOLD}Veux-tu quand même exécuter cette commande ? (oui/non)${NC}"
        read -r response

        if [[ "$response" =~ ^(oui|o|yes|y)$ ]]; then
            log "WARN" "Exécution forcée par l'utilisateur : $cmd"
            echo -e "${YELLOW}[ALERTE]${NC} Exécution forcée..."
            execute_command "$cmd"
        else
            log "INFOS" "Exécution annulée par l'utilisateur."
            echo -e "${GREEN}[INFO]${NC}  Exécution annulée. Bonne décision !"
        fi

    else
        echo -e "${GREEN}[OK]${NC}    Commande sûre : $cmd"
        log "INFOS" "Commande sûre validée : $cmd"
        show_command_info "$cmd"
        execute_command "$cmd"
    fi
}

# ============================================================
#  INFOS SUR LA COMMANDE
# ============================================================
show_command_info() {
    local cmd="$1"

    if echo "$cmd" | grep -q "|"; then
        local pipe_count
        pipe_count=$(echo "$cmd" | tr -cd '|' | wc -c)
        log "INFOS" "Commande avec $pipe_count pipe(s) détecté(s)"
    fi

    if echo "$cmd" | grep -qE '[><]'; then
        log "INFOS" "Redirection détectée dans la commande"
    fi

    if echo "$cmd" | grep -q "sudo"; then
        log "WARN" "Commande avec privilèges sudo"
    fi
}

# ============================================================
#  EXÉCUTION RÉELLE
# ============================================================
execute_command() {
    local cmd="$1"
    local start_time end_time duration

    start_time=$(date +%s%N)

    log "INFOS" "Exécution : $cmd"
    echo -e "${CYAN}── Sortie de la commande ──────────────────────${NC}"

    eval "$cmd"
    local exit_code=$?

    end_time=$(date +%s%N)
    duration=$(( (end_time - start_time) / 1000000 ))

    echo -e "${CYAN}── Fin ────────────────────────────────────────${NC}"

    if [[ $exit_code -eq 0 ]]; then
        log "INFOS" "Commande terminée avec succès en ${duration}ms (code : $exit_code)"
    else
        log "ERROR" "Commande terminée avec erreur en ${duration}ms (code : $exit_code)"
    fi

    return $exit_code
}

# ============================================================
#  ANALYSE DE .bash_history — option -a
# ============================================================
analyze_history() {
    local history_file="$HOME/.bash_history"

    if [[ ! -f "$history_file" ]]; then
        log "WARN" "Fichier .bash_history introuvable"
        return
    fi

    log "INFOS" "Analyse de $history_file..."
    echo -e "\n${BOLD}${CYAN}=== Rapport d'analyse de l'historique ===${NC}"

    # ── Top 5 commandes les plus utilisées ──────────────────
    echo -e "\n${BOLD}Top 5 commandes les plus utilisées :${NC}"
    awk '{print $1}' "$history_file" \
        | sort | uniq -c | sort -rn \
        | head -5 \
        | awk '{printf "  %s fois : %s\n", $1, $2}'

    # ── Commandes dangereuses dans l'historique ──────────────
    echo -e "\n${BOLD}Commandes dangereuses trouvées dans l'historique :${NC}"
    local found=false

    for pattern in "${!DANGEROUS_CMDS[@]}"; do
        local count
        count=$(grep -cF "$pattern" "$history_file" 2>/dev/null)
        count=$(echo "$count" | tr -d '[:space:]')
        if [[ "$count" =~ ^[0-9]+$ ]] && [[ "$count" -gt 0 ]]; then
            echo -e "  ${RED}$count fois${NC} : $pattern"
            echo -e "  ${YELLOW}  → ${DANGEROUS_REASONS[$pattern]}${NC}"
            found=true
        fi
    done

    if ! $found; then
        echo -e "  ${GREEN}Aucune commande dangereuse trouvée.${NC}"
    fi

    # ── Nombre d'utilisations de sudo ───────────────────────
    local sudo_count
    sudo_count=$(grep -c "^sudo" "$history_file" 2>/dev/null)
    sudo_count=$(echo "$sudo_count" | tr -d '[:space:]')
    [[ ! "$sudo_count" =~ ^[0-9]+$ ]] && sudo_count=0
    echo -e "\n${BOLD}Utilisation de sudo :${NC} $sudo_count fois"

    local total
    total=$(wc -l < "$history_file")
    echo -e "${BOLD}Total commandes dans l'historique :${NC} $total"

    log "INFOS" "Analyse de l'historique terminée"
}
