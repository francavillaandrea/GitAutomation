#!/bin/bash

# ═══════════════════════════════════════════════════════════════════════════
#  Git Repository Manager - Professional Edition
#  Versione: 2.0 | Autore: Andrea Francavilla | Licenza: MIT
# ═══════════════════════════════════════════════════════════════════════════

# Gestione errori migliorata senza bloccare lo script

VERSION="2.0"

# ────────────────────────────────────────────────────────────────────────────
#  INIZIALIZZAZIONE COLORI
# ────────────────────────────────────────────────────────────────────────────

init_colors() {
    if [ -t 1 ] && command -v tput &> /dev/null; then
        RED=$(tput setaf 1)
        BRIGHT_RED=$(tput setaf 9)
        GREEN=$(tput setaf 2)
        BRIGHT_GREEN=$(tput setaf 10)
        YELLOW=$(tput setaf 3)
        BRIGHT_YELLOW=$(tput setaf 11)
        BLUE=$(tput setaf 4)
        BRIGHT_BLUE=$(tput setaf 12)
        CYAN=$(tput setaf 6)
        BRIGHT_CYAN=$(tput setaf 14)
        MAGENTA=$(tput setaf 5)
        BRIGHT_MAGENTA=$(tput setaf 13)
        WHITE=$(tput setaf 7)
        GRAY=$(tput setaf 8)
        BOLD=$(tput bold)
        DIM=$(tput dim)
        NC=$(tput sgr0)
    else
        RED=$'\033[0;31m'
        BRIGHT_RED=$'\033[1;31m'
        GREEN=$'\033[0;32m'
        BRIGHT_GREEN=$'\033[1;32m'
        YELLOW=$'\033[1;33m'
        BRIGHT_YELLOW=$'\033[1;93m'
        BLUE=$'\033[0;34m'
        BRIGHT_BLUE=$'\033[1;34m'
        CYAN=$'\033[0;36m'
        BRIGHT_CYAN=$'\033[1;36m'
        MAGENTA=$'\033[0;35m'
        BRIGHT_MAGENTA=$'\033[1;35m'
        WHITE=$'\033[1;37m'
        GRAY=$'\033[0;90m'
        BOLD=$'\033[1m'
        DIM=$'\033[2m'
        NC=$'\033[0m'
    fi
}

init_colors

# ────────────────────────────────────────────────────────────────────────────
#  CARATTERI UNICODE
# ────────────────────────────────────────────────────────────────────────────

BOX_TL='╭'; BOX_TR='╮'; BOX_BL='╰'; BOX_BR='╯'
BOX_H='─'; BOX_V='│'; BOX_CROSS='┼'
ARROW_R='▶'; ARROW_L='◀'; ARROW_U='▲'; ARROW_D='▼'
DOT='●'; CHECK='✓'; CROSS='✗'; WARN='⚠'; INFO='ℹ'
STAR='★'; DIAMOND='◆'; CIRCLE='○'

# ────────────────────────────────────────────────────────────────────────────
#  VERIFICA PREREQUISITI
# ────────────────────────────────────────────────────────────────────────────

check_prerequisites() {
    [ -z "${BASH_VERSION:-}" ] && {
        echo -e "${RED}${CROSS} Errore: Richiede Git Bash${NC}"
        echo "Scarica da: https://git-scm.com/downloads"
        exit 1
    }
    
    command -v git &> /dev/null || {
        echo -e "${RED}${CROSS} Errore: Git non installato${NC}"
        echo "Scarica da: https://git-scm.com/downloads"
        exit 1
    }
}

check_prerequisites

# ────────────────────────────────────────────────────────────────────────────
#  CONFIGURAZIONE PERCORSI
# ────────────────────────────────────────────────────────────────────────────

CONFIG_DIR="$HOME/Documents/Commit Script"
CONFIG_FILE="$CONFIG_DIR/repos.conf"
ENV_FILE="$CONFIG_DIR/.env"
LOG_FILE="$CONFIG_DIR/git_manager.log"
LOGS_JSON="$CONFIG_DIR/logs.json"
BACKUP_DIR="$CONFIG_DIR/backups"
PLUGINS_DIR="$CONFIG_DIR/plugins"

mkdir -p "$CONFIG_DIR" "$BACKUP_DIR" "$PLUGINS_DIR" 2>/dev/null || true

# ────────────────────────────────────────────────────────────────────────────
#  VARIABILI GLOBALI
# ────────────────────────────────────────────────────────────────────────────

DRY_RUN=false
INVALID_REPOS=()
REPOS=()

# ────────────────────────────────────────────────────────────────────────────
#  FUNZIONI UTILITÀ BASE
# ────────────────────────────────────────────────────────────────────────────

log_action() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE" 2>/dev/null || true
}

show_error() {
    echo -e "${BRIGHT_RED}${CROSS}${NC} ${BOLD}Errore:${NC} ${RED}$1${NC}" >&2
    log_action "ERROR: $1"
}

show_success() {
    echo -e "${BRIGHT_GREEN}${CHECK}${NC} ${BOLD}Successo:${NC} ${GREEN}$1${NC}"
    log_action "SUCCESS: $1"
}

show_info() {
    echo -e "${BRIGHT_CYAN}${INFO}${NC} ${BOLD}Info:${NC} ${CYAN}$1${NC}"
}

show_warning() {
    echo -e "${BRIGHT_YELLOW}${WARN}${NC} ${BOLD}Attenzione:${NC} ${YELLOW}$1${NC}"
    log_action "WARNING: $1"
}

# ────────────────────────────────────────────────────────────────────────────
#  INTERFACCIA GRAFICA
# ────────────────────────────────────────────────────────────────────────────

show_header() {
    clear
    local width=72
    local title="★ Git Repository Manager v${VERSION}"
    local title_len=${#title}
    local padding=$(( (width - title_len - 2) / 2 ))
    
    printf "${BRIGHT_CYAN}${BOX_TL}"
    printf "%${width}s" | tr ' ' "${BOX_H}"
    printf "${BOX_TR}${NC}\n"
    
    printf "${BRIGHT_CYAN}${BOX_V}${NC}"
    printf "%${padding}s" ""
    printf "${BOLD}${BRIGHT_MAGENTA}${STAR} Git Repository Manager${NC} ${BRIGHT_CYAN}v${VERSION}${NC}"
    printf "%$((width - padding - title_len + 2))s" ""
    printf "${BRIGHT_CYAN}${BOX_V}${NC}\n"
    
    printf "${BRIGHT_CYAN}${BOX_BL}"
    printf "%${width}s" | tr ' ' "${BOX_H}"
    printf "${BOX_BR}${NC}\n"
    echo
}

show_separator() {
    local width=72
    printf "${GRAY}"
    printf "%${width}s" | tr ' ' "${BOX_H}"
    printf "${NC}\n"
}

show_progress() {
    local current=$1 total=$2 width=50
    local percentage=$((current * 100 / total))
    local filled=$((width * current / total))
    local bar=""
    
    for ((i=0; i<filled; i++)); do bar+="█"; done
    for ((i=filled; i<width; i++)); do bar+="░"; done
    
    printf "\r${CYAN}[${NC}${GREEN}%s${NC}${CYAN}]${NC} ${BOLD}%3d%%${NC} (%d/%d)" \
        "$bar" "$percentage" "$current" "$total"
}

confirm_action() {
    local message="$1" default="${2:-n}" response
    if [ "$default" = "s" ]; then
        read -p "$message (S/n): " response
    else
        read -p "$message (s/N): " response
    fi
    response=${response:-$default}
    [[ "$response" =~ ^[Ss]$ ]]
}

select_folder() {
    local title="$1" folder_path
    folder_path=$(powershell.exe -Command "
        Add-Type -AssemblyName System.Windows.Forms
        \$fb = New-Object System.Windows.Forms.FolderBrowserDialog
        \$fb.Description = '$title'
        \$fb.RootFolder = 'MyComputer'
        if (\$fb.ShowDialog() -eq 'OK') { \$fb.SelectedPath }
    " 2>/dev/null | tr -d '\r' || echo "")
    
    [ -n "$folder_path" ] && echo "$folder_path" | sed 's/\\/\//g; s/^\([A-Z]\):/\/\L\1/' || echo ""
}

# ────────────────────────────────────────────────────────────────────────────
#  GESTIONE REPOSITORY
# ────────────────────────────────────────────────────────────────────────────

check_repo() {
    local repo_path="$1"
    if [ ! -d "$repo_path" ]; then
        echo "NOT_EXISTS"
        return 1
    fi
    if ! (cd "$repo_path" 2>/dev/null && git rev-parse --git-dir &> /dev/null); then
        echo "NOT_GIT"
        return 1
    fi
    echo "VALID"
    return 0
}

get_repo_error_message() {
    local repo_path="$1"
    local check_result=$(check_repo "$repo_path" 2>/dev/null)
    case "$check_result" in
        "NOT_EXISTS") echo "La cartella non esiste più" ;;
        "NOT_GIT") echo "Non è una repository Git valida" ;;
        *) echo "Errore sconosciuto" ;;
    esac
}

is_repo_already_added() {
    local repo_path="$1"
    for existing in "${REPOS[@]}"; do
        [ "$existing" = "$repo_path" ] && return 0
    done
    return 1
}

find_repos_in_folder() {
    local search_path="$1" max_depth="${2:-5}" count=0
    [ ! -d "$search_path" ] && return 1
    
    echo -e "${BRIGHT_CYAN}${INFO}${NC} ${BOLD}Info:${NC} ${CYAN}Scansione: $search_path (profondità: $max_depth)${NC}" >&2
    
    while IFS= read -r -d '' git_dir; do
        local repo_dir="${git_dir%/.git}"
        local check_result=$(check_repo "$repo_dir" 2>/dev/null)
        if [ "$check_result" = "VALID" ]; then
            echo "$repo_dir"
            ((count++))
            printf "\rTrovate: %d repository..." "$count" >&2
        fi
    done < <(find "$search_path" -maxdepth "$max_depth" -name ".git" -type d -print0 2>/dev/null)
    echo "" >&2
}

get_repo_status() {
    local repo_path="$1"
    cd "$repo_path" 2>/dev/null || return 1
    local changes=$(git status --porcelain 2>/dev/null | wc -l)
    local ahead=$(git rev-list --count @{u}..HEAD 2>/dev/null || echo "0")
    local behind=$(git rev-list --count HEAD..@{u} 2>/dev/null || echo "0")
    local status="${GREEN}${DOT}${NC}"
    [ "$changes" -gt 0 ] && status="${YELLOW}${DOT}${NC}"
    [ "$ahead" -gt 0 ] || [ "$behind" -gt 0 ] && status="$status ${CYAN}↕${NC}"
    echo -e "$status"
}

get_repo_info() {
    local repo_path="$1"
    cd "$repo_path" 2>/dev/null || return 1
    local branch=$(git branch --show-current 2>/dev/null || echo "detached")
    local changes=$(git status --porcelain 2>/dev/null | wc -l)
    local ahead=$(git rev-list --count @{u}..HEAD 2>/dev/null || echo "0")
    local behind=$(git rev-list --count HEAD..@{u} 2>/dev/null || echo "0")
    local last_commit=$(git log -1 --pretty=format:"%ar" 2>/dev/null || echo "N/A")
    
    echo -e "${BOLD}Branch:${NC} $branch"
    echo -e "${BOLD}Modifiche:${NC} $changes file(s)"
    echo -e "${BOLD}Commit avanti:${NC} $ahead"
    echo -e "${BOLD}Commit indietro:${NC} $behind"
    echo -e "${BOLD}Ultimo commit:${NC} $last_commit"
}

has_uncommitted_changes() {
    local repo_path="$1"
    cd "$repo_path" 2>/dev/null || return 1
    [ -n "$(git status --porcelain 2>/dev/null)" ]
}

# ────────────────────────────────────────────────────────────────────────────
#  GESTIONE FILE .ENV
# ────────────────────────────────────────────────────────────────────────────

init_env_file() {
    [ -f "$ENV_FILE" ] && return 0
    
    cat > "$ENV_FILE" <<EOF
# Git Repository Manager - Environment Configuration
# Versione: $VERSION | Creato: $(date '+%Y-%m-%d %H:%M:%S')
# Modifica queste variabili secondo le tue esigenze

# Configurazione Git
GIT_USER_NAME=""
GIT_USER_EMAIL=""

# Configurazione operazioni
PARALLEL_JOBS="4"
AUTO_STASH_ON_PULL="true"
AUTO_COMMIT="false"
AUTO_COMMIT_MESSAGE="Auto-update {repo} - {date}"
BRANCH_PROTECTION="true"
PROTECTED_BRANCHES="main,master"

# Configurazione logging
LOG_LEVEL="INFO"
LOG_MAX_SIZE="10M"

# Configurazione scansione
SCAN_MAX_DEPTH="5"

# Modalità avanzate
DRY_RUN="false"
ENABLE_NOTIFICATIONS="true"
EOF
    
    show_success "File .env creato: $ENV_FILE"
    log_action "File .env creato automaticamente"
}

validate_env() {
    if [ -n "${PARALLEL_JOBS:-}" ]; then
        if ! [[ "$PARALLEL_JOBS" =~ ^[0-9]+$ ]] || [ "$PARALLEL_JOBS" -lt 1 ] || [ "$PARALLEL_JOBS" -gt 16 ]; then
            show_warning "PARALLEL_JOBS non valido ($PARALLEL_JOBS), uso default: 4"
            export PARALLEL_JOBS="4"
        fi
    else
        export PARALLEL_JOBS="4"
    fi
    
    if [ -n "${AUTO_COMMIT:-}" ]; then
        [[ ! "$AUTO_COMMIT" =~ ^(true|false)$ ]] && {
            show_warning "AUTO_COMMIT non valido ($AUTO_COMMIT), uso default: false"
            export AUTO_COMMIT="false"
        }
    else
        export AUTO_COMMIT="false"
    fi
    
    if [ -n "${DRY_RUN_ENV:-}" ]; then
        [[ ! "$DRY_RUN_ENV" =~ ^(true|false)$ ]] && export DRY_RUN_ENV="false"
        [ "$DRY_RUN_ENV" = "true" ] && DRY_RUN=true
    fi
    
    log_action "Validazione .env completata"
}

load_env() {
    [ ! -f "$ENV_FILE" ] && return 0
    
    while IFS= read -r line || [ -n "$line" ]; do
        [[ "$line" =~ ^[[:space:]]*# ]] && continue
        [[ -z "${line// }" ]] && continue
        
        if [[ "$line" =~ ^[[:space:]]*([A-Z_][A-Z0-9_]*)=(.*)$ ]]; then
            local key="${BASH_REMATCH[1]}"
            local value="${BASH_REMATCH[2]}"
            value="${value#\"}"
            value="${value%\"}"
            value="${value#\'}"
            value="${value%\'}"
            export "$key=$value"
        fi
    done < "$ENV_FILE"
    
    validate_env
    log_action "Variabili caricate e validate da .env"
}

# ────────────────────────────────────────────────────────────────────────────
#  GESTIONE CONFIGURAZIONE REPOSITORY
# ────────────────────────────────────────────────────────────────────────────

clean_config_file() {
    [ ! -f "$CONFIG_FILE" ] && return 0
    
    local temp_file="${CONFIG_FILE}.tmp.$$"
    local cleaned=false
    
    while IFS= read -r line || [ -n "$line" ]; do
        local clean_line="$line"
        clean_line="${clean_line//$'\x1b'\[[0-9;]*m/}"
        clean_line="${clean_line//$'\x1b'\[[0-9;]*[a-zA-Z]/}"
        
        [ -z "$clean_line" ] && continue
        [[ "$clean_line" =~ Scansione ]] && continue
        [[ "$clean_line" =~ "Questo potrebbe richiedere" ]] && continue
        [[ "$clean_line" =~ "Trovate:" ]] && [[ "$clean_line" =~ repository ]] && continue
        
        echo "$clean_line"
        cleaned=true
    done < "$CONFIG_FILE" > "$temp_file" 2>/dev/null
    
    if [ -f "$temp_file" ] && [ "$cleaned" = true ]; then
        mv "$temp_file" "$CONFIG_FILE" 2>/dev/null || {
            cat "$temp_file" > "$CONFIG_FILE" 2>/dev/null || true
            rm -f "$temp_file" 2>/dev/null || true
        }
    else
        rm -f "$temp_file" 2>/dev/null || true
    fi
}

load_repos() {
    REPOS=()
    INVALID_REPOS=()
    [ ! -f "$CONFIG_FILE" ] && return 1
    
    clean_config_file
    
    while IFS= read -r line || [ -n "$line" ]; do
        line="${line//$'\x1b'\[[0-9;]*m/}"
        line="${line//$'\x1b'\[[0-9;]*[a-zA-Z]/}"
        [ -z "$line" ] && continue
        [[ "$line" =~ ^[[:space:]]*# ]] && continue
        [[ "$line" =~ Scansione ]] && continue
        [[ "$line" =~ "Questo potrebbe richiedere" ]] && continue
        
        local check_result=$(check_repo "$line" 2>/dev/null)
        if [ "$check_result" = "VALID" ]; then
            REPOS+=("$line")
        else
            INVALID_REPOS+=("$line")
            local error_msg=$(get_repo_error_message "$line")
            echo -e "${RED}${CROSS}${NC} ${BOLD}Repository difettosa:${NC} ${YELLOW}$(basename "$line")${NC}"
            echo -e "   ${DIM}Percorso:${NC} $line"
            echo -e "   ${RED}Problema:${NC} $error_msg"
            echo
        fi
    done < "$CONFIG_FILE"
    
    [ ${#REPOS[@]} -gt 0 ] && show_success "Repository caricate: ${#REPOS[@]}"
    
    if [ ${#INVALID_REPOS[@]} -gt 0 ]; then
        echo
        show_warning "Attenzione: ${#INVALID_REPOS[@]} repository difettose trovate!"
        echo -e "${YELLOW}Usa l'opzione 'Rimuovi' dal menu per eliminarle dalla lista.${NC}"
        echo
    fi
    
    log_action "Caricate ${#REPOS[@]} repository valide, ${#INVALID_REPOS[@]} invalide"
}

save_repos() {
    [ -f "$CONFIG_FILE" ] && cp "$CONFIG_FILE" "$BACKUP_DIR/repos.conf.$(date +%Y%m%d_%H%M%S).bak" 2>/dev/null || true
    
    {
        echo "# Git Repository Manager - File di Configurazione"
        echo "# Versione: $VERSION | Aggiornato: $(date '+%Y-%m-%d %H:%M:%S')"
        echo ""
        echo "# Aggiungi qui i percorsi delle tue repository Git (uno per riga)"
        echo "# Linee che iniziano con # sono commenti"
        echo ""
        for repo in "${REPOS[@]}"; do
            echo "$repo" | sed 's/\x1b\[[0-9;]*m//g' | sed 's/\x1b\[[0-9;]*[a-zA-Z]//g'
        done
    } > "$CONFIG_FILE"
    
    show_success "Configurazione salvata (${#REPOS[@]} repository)"
    log_action "Salvate ${#REPOS[@]} repository"
}

# ────────────────────────────────────────────────────────────────────────────
#  SETUP INIZIALE
# ────────────────────────────────────────────────────────────────────────────

initial_setup() {
    show_header
    echo -e "${BOLD}${MAGENTA}Benvenuto in Git Repository Manager!${NC}"
    echo
    echo "Gestisci multiple repository Git da un'unica interfaccia."
    echo
    echo -e "${CYAN}Funzionalità:${NC}"
    echo "  • Push/Pull automatico | • Monitoraggio real-time"
    echo "  • Scansione automatica | • Backup e logging"
    read -p $'\nPremi Invio per iniziare...'
    
    REPOS=()
    while true; do
        show_header
        echo -e "${BOLD}Configurazione Repository${NC}"
        echo -e "Configurate: ${GREEN}${#REPOS[@]}${NC}"
        echo
        echo -e "${YELLOW}Opzioni:${NC}"
        echo -e "1. ${CYAN}Scansiona cartella${NC}"
        echo -e "2. ${CYAN}Clona da URL${NC}"
        echo -e "0. ${GREEN}Completa${NC}"
        echo
        read -p "Scelta: " choice
        
        case $choice in
            1)
                echo
                show_info "Seleziona cartella..."
                local path=$(select_folder "Seleziona cartella per repository Git")
                [ -z "$path" ] && { show_error "Nessuna selezione"; sleep 2; continue; }
                
                local check_result=$(check_repo "$path" 2>/dev/null)
                if [ "$check_result" = "VALID" ]; then
                    is_repo_already_added "$path" && show_error "Già presente" || {
                        REPOS+=("$path")
                        show_success "Aggiunta: $(basename "$path")"
                    }
                    sleep 2
                    continue
                fi
                
                read -p $'\nProfondità scansione (default 5, max 10): ' depth
                depth=$((${depth:-5} > 10 ? 10 : ${depth:-5}))
                
                mapfile -t found < <(find_repos_in_folder "$path" "$depth")
                [ ${#found[@]} -eq 0 ] && { show_error "Nessuna repository trovata"; sleep 2; continue; }
                
                echo
                show_success "Trovate ${#found[@]} repository!"
                echo
                local added=0 skipped=0
                for repo in "${found[@]}"; do
                    is_repo_already_added "$repo" && ((skipped++)) || {
                        REPOS+=("$repo")
                        echo -e "${GREEN}${CHECK}${NC} $(basename "$repo")"
                        ((added++))
                    }
                done
                echo
                show_success "Aggiunte $added"
                [ $skipped -gt 0 ] && show_info "$skipped già presenti"
                sleep 2
                ;;
            2)
                echo
                read -p "URL: " url
                read -p "Nome cartella: " name
                [ -z "$url" ] || [ -z "$name" ] && { show_error "Dati mancanti"; sleep 2; continue; }
                show_info "Seleziona destinazione..."
                local dest=$(select_folder "Destinazione")
                dest="${dest:-$HOME/Desktop/Repos}/$name"
                is_repo_already_added "$dest" && { show_error "Già presente"; sleep 2; continue; }
                mkdir -p "$dest" 2>/dev/null || true
                git clone "$url" "$dest" && {
                    REPOS+=("$dest")
                    show_success "Clonata"
                } || show_error "Fallita"
                sleep 2
                ;;
            0)
                [ ${#REPOS[@]} -eq 0 ] && {
                    show_warning "Aggiungi almeno una repository!"
                    sleep 2
                } || break
                ;;
            *)
                show_error "Scelta non valida"
                sleep 1
                ;;
        esac
    done
    
    save_repos
    show_header
    echo -e "${GREEN}${BOLD}${CHECK} Configurazione completata!${NC}"
    echo
    echo "Repository: ${GREEN}${#REPOS[@]}${NC} | Config: ${CYAN}$CONFIG_FILE${NC}"
    log_action "Setup completato: ${#REPOS[@]} repository"
    read -p $'\nPremi Invio...'
}

# ────────────────────────────────────────────────────────────────────────────
#  OPERAZIONI GIT
# ────────────────────────────────────────────────────────────────────────────

push_repo() {
    local repo="$1" auto="${2:-false}"
    cd "$repo" 2>/dev/null || { show_error "Accesso negato: $repo"; return 1; }
    git status &> /dev/null || { show_error "Repository non valida"; return 1; }
    
    local branch=$(git branch --show-current 2>/dev/null || echo "detached")
    local changes=$(git status --porcelain 2>/dev/null | wc -l)
    
    if [ "$auto" = "false" ] && [ "$DRY_RUN" != "true" ]; then
        echo
        echo -e "${BOLD}${CYAN}Conferma Push${NC}"
        echo -e "${BOLD}Repository:${NC} $(basename "$repo")"
        echo -e "${BOLD}Branch:${NC} $branch"
        echo -e "${BOLD}File modificati:${NC} $changes"
        echo
        
        if is_protected_branch "$branch"; then
            echo -e "${BRIGHT_RED}${WARN}${NC} ${BOLD}ATTENZIONE: Branch protetto!${NC}"
            echo -e "Stai per fare push su: ${RED}${BOLD}$branch${NC}"
            confirm_protected_branch "$branch" || {
                show_warning "Operazione annullata"
                return 1
            }
        fi
        
        [ "$changes" -gt 0 ] && {
            echo
            echo -e "${YELLOW}Modifiche:${NC}"
            git status -s
            echo
        }
    fi
    
    [ -z "$(git status --porcelain 2>/dev/null)" ] && {
        show_info "Nessuna modifica"
        return 0
    }
    
    [ "$DRY_RUN" = "true" ] && {
        show_info "[DRY-RUN] Simulazione push su $branch"
        git status -s
        return 0
    }
    
    git add . 2>/dev/null || { show_error "Git add fallito"; return 1; }
    
    local msg
    if [ "$auto" = "true" ]; then
        msg="Auto-update $(basename "$repo") - $(date '+%Y-%m-%d %H:%M')"
    else
        read -p "Messaggio commit (Invio=default): " msg
        msg=${msg:-"Update $(basename "$repo")"}
    fi
    
    git commit -m "$msg" 2>/dev/null && git push 2>/dev/null && {
    show_success "Push completato"
    log_action "Push: $(basename "$repo")"
        send_notification "Push Completato" "$(basename "$repo") - $branch" "success"
        return 0
    } || {
        show_error "Push fallito"
        send_notification "Push Fallito" "$(basename "$repo") - $branch" "error"
        return 1
    }
}

pull_repo() {
    local repo="$1" stash="n"
    cd "$repo" 2>/dev/null || { show_error "Accesso negato: $repo"; return 1; }
    git status &> /dev/null || { show_error "Repository non valida"; return 1; }
    
    local branch=$(git branch --show-current 2>/dev/null || echo "detached")
    
    [ "$DRY_RUN" = "true" ] && {
        show_info "[DRY-RUN] Simulazione pull da $branch"
        git status -s
        return 0
    }
    
    if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
        echo -e "${YELLOW}Modifiche locali:${NC}"
        git status -s
        [ "${AUTO_STASH_ON_PULL:-true}" = "true" ] && {
            stash="s"
            git stash 2>/dev/null || { show_error "Stash fallito"; return 1; }
        } || {
            confirm_action "Stash?" && {
                stash="s"
                git stash 2>/dev/null || { show_error "Stash fallito"; return 1; }
            }
        }
    fi
    
    if git pull 2>/dev/null; then
        [ "$stash" = "s" ] && git stash pop 2>/dev/null || true
    show_success "Pull completato"
    log_action "Pull: $(basename "$repo")"
        send_notification "Pull Completato" "$(basename "$repo") - $branch" "success"
        return 0
    else
        show_error "Pull fallito"
        [ "$stash" = "s" ] && git stash pop 2>/dev/null || true
        send_notification "Pull Fallito" "$(basename "$repo") - $branch" "error"
        return 1
    fi
}

is_protected_branch() {
    local branch="$1"
    [ "${BRANCH_PROTECTION:-true}" != "true" ] && return 1
    local protected="${PROTECTED_BRANCHES:-main,master}"
    IFS=',' read -ra BRANCHES <<< "$protected"
    for protected_branch in "${BRANCHES[@]}"; do
        [ "$branch" = "$protected_branch" ] && return 0
    done
    return 1
}

confirm_protected_branch() {
    local branch="$1"
    is_protected_branch "$branch" || return 0
    confirm_action "Confermi l'operazione?" "n"
}

send_notification() {
    local title="$1" message="$2" type="${3:-info}"
    [ "${ENABLE_NOTIFICATIONS:-true}" != "true" ] && return 0
    
    if [[ "$OSTYPE" == "msys" ]] || [[ "$OSTYPE" == "win32" ]]; then
        powershell.exe -Command "
            [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
            \$template = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText02)
            \$textNodes = \$template.GetElementsByTagName('text')
            \$textNodes.Item(0).AppendChild(\$template.CreateTextNode('$title')) | Out-Null
            \$textNodes.Item(1).AppendChild(\$template.CreateTextNode('$message')) | Out-Null
            \$toast = [Windows.UI.Notifications.ToastNotification]::new(\$template)
            [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('Git Repository Manager').Show(\$toast)
        " 2>/dev/null || true
    elif command -v notify-send &> /dev/null; then
        notify-send "$title" "$message" --icon=git 2>/dev/null || true
    fi
}

# ────────────────────────────────────────────────────────────────────────────
#  MENU E INTERFACCIA
# ────────────────────────────────────────────────────────────────────────────

count_repos_with_changes() {
    local count=0
    for repo in "${REPOS[@]}"; do
        has_uncommitted_changes "$repo" && ((count++))
    done
    echo $count
}

show_menu() {
    show_header
    
    if [ ${#REPOS[@]} -gt 0 ] || [ ${#INVALID_REPOS[@]} -gt 0 ] || [ "$DRY_RUN" = "true" ]; then
        local repos_with_changes=$(count_repos_with_changes)
        
        echo -e "${BOLD}${CYAN}${BOX_V}${NC} ${CYAN}Stato Sistema${NC}"
        [ ${#REPOS[@]} -gt 0 ] && echo -e "${BOLD}${CYAN}${BOX_V}${NC}   ${GREEN}${CHECK}${NC} Repository attive: ${BOLD}${GREEN}${#REPOS[@]}${NC}"
        [ $repos_with_changes -gt 0 ] && echo -e "${BOLD}${CYAN}${BOX_V}${NC}   ${YELLOW}${WARN}${NC} ${BOLD}${YELLOW}Repository con modifiche: $repos_with_changes${NC} ${DIM}(da committare)${NC}"
        [ ${#INVALID_REPOS[@]} -gt 0 ] && echo -e "${BOLD}${CYAN}${BOX_V}${NC}   ${RED}${WARN}${NC} Repository difettose: ${BOLD}${RED}${#INVALID_REPOS[@]}${NC}"
        [ "$DRY_RUN" = "true" ] && echo -e "${BOLD}${CYAN}${BOX_V}${NC}   ${YELLOW}${INFO}${NC} Modalità: ${BOLD}${YELLOW}DRY-RUN${NC}"
        show_separator
        echo
    fi
    
    echo -e "${BOLD}${BRIGHT_YELLOW}${DIAMOND} Operazioni Batch${NC}"
    echo -e "  ${CYAN}1.${NC} ${BOLD}Push tutte${NC}          ${DIM}Esegue push su tutte le repository${NC}"
    echo -e "  ${CYAN}2.${NC} ${BOLD}Pull tutte${NC}          ${DIM}Esegue pull su tutte le repository${NC}"
    echo -e "  ${CYAN}3.${NC} ${BOLD}Push selezionate${NC}    ${DIM}Push solo su repository selezionate${NC}"
    echo -e "  ${CYAN}4.${NC} ${BOLD}Pull selezionate${NC}    ${DIM}Pull solo su repository selezionate${NC}"
    echo -e "  ${CYAN}5.${NC} ${BOLD}Status tutte${NC}       ${DIM}Mostra stato di tutte le repository${NC}"
    echo -e "  ${CYAN}6.${NC} ${BOLD}Fetch tutte${NC}        ${DIM}Aggiorna riferimenti remoti${NC}"
    echo
    echo -e "${BOLD}${BRIGHT_YELLOW}${DIAMOND} Gestione Repository${NC}"
    echo -e "  ${CYAN}7.${NC} ${BOLD}Singola repository${NC}  ${DIM}Gestisci una repository specifica${NC}"
    echo -e "  ${CYAN}8.${NC} ${BOLD}Aggiungi${NC}            ${DIM}Aggiungi nuove repository${NC}"
    echo -e "  ${CYAN}9.${NC} ${BOLD}Rimuovi${NC}            ${DIM}Rimuovi repository dalla lista${NC}"
    echo -e "  ${CYAN}10.${NC} ${BOLD}Lista${NC}             ${DIM}Visualizza tutte le repository${NC}"
    echo -e "  ${CYAN}11.${NC} ${BOLD}Esporta report${NC}    ${DIM}Esporta report in CSV/JSON/MD${NC}"
    echo
    echo -e "${BOLD}${BRIGHT_YELLOW}${DIAMOND} Utilità Avanzate${NC}"
    echo -e "  ${CYAN}12.${NC} ${BOLD}Storico operazioni${NC} ${DIM}Visualizza storico operazioni${NC}"
    echo -e "  ${CYAN}13.${NC} ${BOLD}Log${NC}                ${DIM}Visualizza log di sistema${NC}"
    echo -e "  ${CYAN}14.${NC} ${BOLD}Dashboard live${NC}     ${DIM}Monitoraggio real-time${NC}"
    echo -e "  ${CYAN}15.${NC} ${BOLD}Dry-run mode${NC}      ${DIM}Simula operazioni senza modifiche${NC}"
    echo -e "  ${CYAN}16.${NC} ${BOLD}Apri config${NC}       ${DIM}Apri cartella configurazione${NC}"
    echo -e "  ${CYAN}17.${NC} ${BOLD}Info${NC}               ${DIM}Informazioni sul programma${NC}"
    echo -e "  ${CYAN}18.${NC} ${BOLD}${BRIGHT_CYAN}Help${NC}               ${DIM}${BRIGHT_CYAN}Guida completa funzionalità${NC}"
    echo
    show_separator
    echo -e "  ${RED}0.${NC} ${BOLD}${RED}Esci${NC}"
    echo
    show_separator
}

# ────────────────────────────────────────────────────────────────────────────
#  FUNZIONI MENU (semplificate per spazio)
# ────────────────────────────────────────────────────────────────────────────

list_repos() {
    show_header
    echo -e "${BOLD}${BRIGHT_CYAN}${STAR} Repository Configurate${NC}"
    echo
    
    if [ ${#REPOS[@]} -eq 0 ] && [ ${#INVALID_REPOS[@]} -eq 0 ]; then
        show_info "Nessuna repository configurata"
        echo
        read -p "Premi Invio per continuare... "
        return
    fi
    
    echo -e "${CYAN}Totale repository:${NC} ${BOLD}${GREEN}${#REPOS[@]}${NC}"
    [ ${#INVALID_REPOS[@]} -gt 0 ] && echo -e "${RED}Repository difettose:${NC} ${BOLD}${RED}${#INVALID_REPOS[@]}${NC}"
    echo
    show_separator
    echo
    
    if [ ${#REPOS[@]} -gt 0 ]; then
        echo -e "${BOLD}${GREEN}${CHECK} Repository Valide:${NC}"
        echo
        for i in "${!REPOS[@]}"; do
            local repo="${REPOS[$i]}"
            local status=$(get_repo_status "$repo")
            echo -e "  ${CYAN}$((i+1)).${NC} $status ${BOLD}$(basename "$repo")${NC}"
            echo -e "     ${DIM}Percorso:${NC} ${CYAN}$repo${NC}"
            
            if has_uncommitted_changes "$repo"; then
                cd "$repo" 2>/dev/null && {
                    local changes=$(git status --porcelain 2>/dev/null | wc -l)
                    local branch=$(git branch --show-current 2>/dev/null || echo "detached")
                    echo -e "     ${YELLOW}${WARN}${NC} ${BOLD}ATTENZIONE:${NC} ${YELLOW}$changes file modificati${NC} su branch ${CYAN}$branch${NC}"
                    echo -e "     ${DIM}Usa 'Singola repository' per vedere i dettagli e committare${NC}"
                }
            fi
            echo
        done
    fi
    
    if [ ${#INVALID_REPOS[@]} -gt 0 ]; then
        show_separator
        echo
        echo -e "${BOLD}${RED}${CROSS} Repository Difettose:${NC}"
        echo
        for invalid in "${INVALID_REPOS[@]}"; do
            local error_msg=$(get_repo_error_message "$invalid")
            echo -e "  ${RED}${CROSS}${NC} ${BOLD}$(basename "$invalid")${NC}"
            echo -e "     ${DIM}Percorso:${NC} ${RED}$invalid${NC}"
            echo -e "     ${RED}${BOLD}Problema:${NC} ${RED}$error_msg${NC}"
            echo -e "     ${YELLOW}${WARN}${NC} ${DIM}Rimuovi questa repository dal menu principale${NC}"
            echo
        done
    fi
    
    show_separator
    echo
    echo -e "${YELLOW}${BOLD}Legenda:${NC}"
    echo -e "  ${GREEN}●${NC} = Repository pulita (nessuna modifica)"
    echo -e "  ${YELLOW}●${NC} = Repository con modifiche non committate"
    echo -e "  ${CYAN}↕${NC} = Repository da sincronizzare (commit avanti/indietro)"
    echo
    read -p "Premi Invio per continuare... "
}

status_all_repos() {
    show_header
    echo -e "${BOLD}${BRIGHT_CYAN}${STAR} Status Tutte le Repository${NC}"
    echo
    show_separator
    echo
    
    [ ${#REPOS[@]} -eq 0 ] && {
        show_info "Nessuna repository configurata"
        echo
        read -p "Premi Invio per continuare... "
        return
    }
    
    local repos_with_changes=0
    for i in "${!REPOS[@]}"; do
        local repo="${REPOS[$i]}"
        local status=$(get_repo_status "$repo")
        
        echo -e "${CYAN}[$((i+1))/${#REPOS[@]}]${NC} $status ${BOLD}${MAGENTA}$(basename "$repo")${NC}"
        echo -e "   ${DIM}Percorso:${NC} $repo"
        
        cd "$repo" 2>/dev/null || {
            echo -e "   ${RED}${CROSS}${NC} ${RED}Errore: impossibile accedere alla repository${NC}"
            echo
            continue
        }
        
        local changes=$(git status --porcelain 2>/dev/null | wc -l)
        local branch=$(git branch --show-current 2>/dev/null || echo "detached")
        local ahead=$(git rev-list --count @{u}..HEAD 2>/dev/null || echo "0")
        local behind=$(git rev-list --count HEAD..@{u} 2>/dev/null || echo "0")
        
        echo -e "   ${CYAN}Branch:${NC} ${BOLD}$branch${NC}"
        
        if [ "$changes" -gt 0 ]; then
            ((repos_with_changes++))
            echo -e "   ${YELLOW}${WARN}${NC} ${BOLD}${YELLOW}ATTENZIONE: $changes file modificati non committati!${NC}"
            echo -e "   ${DIM}Usa 'Singola repository' per vedere i dettagli e committare${NC}"
        else
            echo -e "   ${GREEN}${CHECK}${NC} Nessuna modifica locale"
        fi
        
        if [ "$ahead" -gt 0 ] || [ "$behind" -gt 0 ]; then
            [ "$ahead" -gt 0 ] && echo -e "   ${CYAN}${ARROW_U}${NC} ${CYAN}$ahead commit${NC} da pushare"
            [ "$behind" -gt 0 ] && echo -e "   ${CYAN}${ARROW_D}${NC} ${CYAN}$behind commit${NC} da scaricare"
        else
            echo -e "   ${GREEN}${CHECK}${NC} Sincronizzata con il remoto"
        fi
        
        echo
    done
    
    show_separator
    echo
    
    if [ $repos_with_changes -gt 0 ]; then
        echo -e "${YELLOW}${BOLD}${WARN} Riepilogo:${NC}"
        echo -e "  ${YELLOW}$repos_with_changes repository${NC} hanno modifiche non committate"
        echo -e "  ${DIM}Considera di fare commit e push per salvare le modifiche${NC}"
        echo
    else
        echo -e "${GREEN}${BOLD}${CHECK} Tutte le repository sono pulite!${NC}"
        echo
    fi
    
    read -p "Premi Invio per continuare... "
}

# ────────────────────────────────────────────────────────────────────────────
#  FUNZIONI MENU COMPLETE
# ────────────────────────────────────────────────────────────────────────────

add_repo() {
    show_header
    echo -e "${BOLD}Aggiungi Repository${NC}"
    echo
    echo -e "1. ${CYAN}Scansiona${NC}"
    echo -e "2. ${CYAN}Clona${NC}"
    echo -e "0. ${YELLOW}Annulla${NC}"
    echo
    read -p "Scelta: " choice
    
    case $choice in
        1)
            show_info "Seleziona cartella..."
            local path=$(select_folder "Seleziona")
            [ -z "$path" ] && { show_error "Nessuna selezione"; return 1; }
            
            local check_result=$(check_repo "$path" 2>/dev/null)
            if [ "$check_result" = "VALID" ]; then
                is_repo_already_added "$path" && { show_error "Già presente"; return 1; }
                REPOS+=("$path")
                save_repos
                show_success "Aggiunta"
                return 0
            fi
            
            read -p $'\nProfondità (default 5): ' depth
            mapfile -t found < <(find_repos_in_folder "$path" "${depth:-5}")
            [ ${#found[@]} -eq 0 ] && { show_error "Nessuna trovata"; return 1; }
            
            echo
            show_success "Trovate ${#found[@]}"
            echo
            local added=0
            for repo in "${found[@]}"; do
                is_repo_already_added "$repo" || {
                    REPOS+=("$repo")
                    echo -e "${GREEN}${CHECK}${NC} $(basename "$repo")"
                    ((added++))
                }
            done
            [ $added -gt 0 ] && save_repos && show_success "Aggiunte $added"
            ;;
        2)
            read -p "URL: " url
            read -p "Nome: " name
            show_info "Destinazione..."
            local dest=$(select_folder "Destinazione")
            dest="${dest:-$HOME/Desktop/Repos}/$name"
            is_repo_already_added "$dest" && { show_error "Già presente"; return 1; }
            mkdir -p "$dest" 2>/dev/null || true
            git clone "$url" "$dest" && {
                REPOS+=("$dest")
                save_repos
                show_success "Clonata"
            } || { show_error "Fallita"; return 1; }
            ;;
        0) return 0 ;;
        *) show_error "Scelta non valida"; return 1 ;;
    esac
}

remove_repo() {
    [ ${#REPOS[@]} -eq 0 ] && { show_info "Nessuna repository"; return; }
    show_header
    echo -e "${BOLD}Rimuovi Repository${NC}"
    echo
    for i in "${!REPOS[@]}"; do
        echo "$((i+1)). $(basename "${REPOS[$i]}")"
    done
    echo -e "0. Annulla"
    echo
    read -p "Seleziona (1-${#REPOS[@]}): " num
    [ "$num" = "0" ] && return 0
    
    if [[ "$num" =~ ^[0-9]+$ ]] && [ "$num" -ge 1 ] && [ "$num" -le ${#REPOS[@]} ]; then
        local removed="${REPOS[$((num-1))]}"
        confirm_action "Rimuovere '$(basename "$removed")'?" && {
            unset 'REPOS[$((num-1))]'
            REPOS=("${REPOS[@]}")
            save_repos
            show_success "Rimossa"
            log_action "Rimossa: $(basename "$removed")"
        }
    else
        show_error "Selezione non valida"
    fi
}

push_all_repos() {
    show_header
    echo -e "${BOLD}Push tutte le repository${NC}"
    echo
    confirm_action "Commit automatici?" "s" && local auto="true" || local auto="false"
    local total=${#REPOS[@]} success=0 failed=0
    
        for i in "${!REPOS[@]}"; do
        local repo="${REPOS[$i]}"
        echo -e "\n${BRIGHT_CYAN}${ARROW_R}${NC} ${CYAN}[$((i+1))/$total]${NC} ${BOLD}${MAGENTA}$(basename "$repo")${NC}"
        show_separator
        push_repo "$repo" "$auto" && ((success++)) || ((failed++))
        [ $((i+1)) -lt $total ] && read -p "Invio..."
    done
    
    echo
    show_separator
    show_success "Completate: $success/$total"
    [ $failed -gt 0 ] && show_error "Fallite: $failed"
    read -p $'\nInvio...'
}

pull_all_repos() {
    show_header
    echo -e "${BOLD}Pull tutte le repository${NC}"
    echo
    local total=${#REPOS[@]} success=0 failed=0
    
    for i in "${!REPOS[@]}"; do
        local repo="${REPOS[$i]}"
        echo -e "\n${BRIGHT_CYAN}${ARROW_R}${NC} ${CYAN}[$((i+1))/$total]${NC} ${BOLD}${MAGENTA}$(basename "$repo")${NC}"
        show_separator
        pull_repo "$repo" && ((success++)) || ((failed++))
        [ $((i+1)) -lt $total ] && read -p "Invio..."
    done
    
    echo
    show_separator
    show_success "Completate: $success/$total"
    [ $failed -gt 0 ] && show_error "Fallite: $failed"
    read -p $'\nInvio...'
}

fetch_all_repos() {
    show_header
    echo -e "${BOLD}Fetch tutte le repository${NC}"
    echo
    local total=${#REPOS[@]} current=0
    for repo in "${REPOS[@]}"; do
        ((current++))
        show_progress $current $total
        cd "$repo" 2>/dev/null && git fetch --all &> /dev/null || true
    done
    echo
    show_success "Fetch completato"
    log_action "Fetch: $total repository"
    sleep 2
}

manage_single_repo() {
    [ ${#REPOS[@]} -eq 0 ] && { show_info "Nessuna repository"; return; }
    show_header
    echo -e "${BOLD}Seleziona Repository${NC}"
    echo
    for i in "${!REPOS[@]}"; do
        echo "$((i+1)). $(get_repo_status "${REPOS[$i]}") $(basename "${REPOS[$i]}")"
    done
    echo
    read -p "Seleziona (1-${#REPOS[@]}): " num
    
    [[ ! "$num" =~ ^[0-9]+$ ]] || [ "$num" -lt 1 ] || [ "$num" -gt ${#REPOS[@]} ] && {
        show_error "Non valida"
        sleep 1
        return
    }
    
    local repo="${REPOS[$((num-1))]}"
    while true; do
        show_header
        echo -e "${BOLD}${MAGENTA}$(basename "$repo")${NC}"
        echo -e "${CYAN}$repo${NC}"
        echo
        get_repo_info "$repo"
        echo
        echo -e "${YELLOW}Operazioni:${NC}"
        echo "1. Push"
        echo "2. Pull"
        echo "3. Status"
        echo "4. Log"
        echo "5. Apri"
        echo "0. Indietro"
        echo
        read -p "Scelta: " op
        
        case $op in
            1) echo; push_repo "$repo"; read -p "Invio..." ;;
            2) echo; pull_repo "$repo"; read -p "Invio..." ;;
            3) echo; cd "$repo" 2>/dev/null && git status; read -p "Invio..." ;;
            4) echo; cd "$repo" 2>/dev/null && git log --oneline -10 --graph --decorate; read -p "Invio..." ;;
            5) explorer "$(cygpath -w "$repo")" 2>/dev/null || true ;;
            0) return ;;
            *) show_error "Non valida"; sleep 1 ;;
        esac
    done
}

push_selected_repos() {
    [ ${#REPOS[@]} -eq 0 ] && { show_info "Nessuna repository"; return; }
    show_header
    echo -e "${BOLD}Push Repository Selezionate${NC}"
    echo
    echo "Inserisci i numeri separati da spazio (es: 1 3 5):"
    read -p "Selezione: " selection
    read -ra indices <<< "$selection"
    local selected=()
    for idx in "${indices[@]}"; do
        [[ "$idx" =~ ^[0-9]+$ ]] && [ "$idx" -ge 1 ] && [ "$idx" -le ${#REPOS[@]} ] && {
            selected+=("${REPOS[$((idx-1))]}")
        }
    done
    [ ${#selected[@]} -eq 0 ] && { show_warning "Nessuna repository selezionata"; return; }
    
    confirm_action "Commit automatici?" "s" && local auto="true" || local auto="false"
    local total=${#selected[@]} success=0 failed=0
    
    for i in "${!selected[@]}"; do
        local repo="${selected[$i]}"
        echo -e "\n${BRIGHT_CYAN}${ARROW_R}${NC} ${CYAN}[$((i+1))/$total]${NC} ${BOLD}${MAGENTA}$(basename "$repo")${NC}"
        show_separator
        push_repo "$repo" "$auto" && ((success++)) || ((failed++))
        [ $((i+1)) -lt $total ] && read -p "Invio..."
    done
    
    echo
    show_separator
    show_success "Completate: $success/$total"
    [ $failed -gt 0 ] && show_error "Fallite: $failed"
    read -p $'\nInvio...'
}

pull_selected_repos() {
    [ ${#REPOS[@]} -eq 0 ] && { show_info "Nessuna repository"; return; }
    show_header
    echo -e "${BOLD}Pull Repository Selezionate${NC}"
    echo
    echo "Inserisci i numeri separati da spazio (es: 1 3 5):"
    read -p "Selezione: " selection
    read -ra indices <<< "$selection"
    local selected=()
    for idx in "${indices[@]}"; do
        [[ "$idx" =~ ^[0-9]+$ ]] && [ "$idx" -ge 1 ] && [ "$idx" -le ${#REPOS[@]} ] && {
            selected+=("${REPOS[$((idx-1))]}")
        }
    done
    [ ${#selected[@]} -eq 0 ] && { show_warning "Nessuna repository selezionata"; return; }
    
    local total=${#selected[@]} success=0 failed=0
    
    for i in "${!selected[@]}"; do
        local repo="${selected[$i]}"
        echo -e "\n${BRIGHT_CYAN}${ARROW_R}${NC} ${CYAN}[$((i+1))/$total]${NC} ${BOLD}${MAGENTA}$(basename "$repo")${NC}"
        show_separator
        pull_repo "$repo" && ((success++)) || ((failed++))
        [ $((i+1)) -lt $total ] && read -p "Invio..."
    done
    
    echo
    show_separator
    show_success "Completate: $success/$total"
    [ $failed -gt 0 ] && show_error "Fallite: $failed"
    read -p $'\nInvio...'
}

export_report() {
    show_header
    echo -e "${BOLD}Esporta Report${NC}"
    echo
    echo "1. CSV"
    echo "2. JSON"
    echo "3. Markdown"
    echo "0. Annulla"
    read -p $'\nFormato: ' format
    
    local timestamp=$(date +%Y%m%d_%H%M%S)
    local export_file
    
    case $format in
        1)
            export_file="$CONFIG_DIR/report_${timestamp}.csv"
            {
                echo "Repository,Branch,Modifiche,Avanti,Indietro,Stato"
                for repo in "${REPOS[@]}"; do
                    cd "$repo" 2>/dev/null || continue
        local branch=$(git branch --show-current 2>/dev/null || echo "detached")
                    local changes=$(git status --porcelain 2>/dev/null | wc -l)
                    local ahead=$(git rev-list --count @{u}..HEAD 2>/dev/null || echo "0")
                    local behind=$(git rev-list --count HEAD..@{u} 2>/dev/null || echo "0")
                    local status="OK"
                    [ "$changes" -gt 0 ] && status="MODIFICHE"
                    [ "$ahead" -gt 0 ] || [ "$behind" -gt 0 ] && status="SYNC"
                    echo "$(basename "$repo"),$branch,$changes,$ahead,$behind,$status"
                done
            } > "$export_file"
            show_success "Report CSV esportato: $export_file"
            ;;
        2)
            export_file="$CONFIG_DIR/report_${timestamp}.json"
            {
                echo "["
                local first=true
                for repo in "${REPOS[@]}"; do
                    cd "$repo" 2>/dev/null || continue
                    [ "$first" = false ] && echo ","
                    first=false
                    local branch=$(git branch --show-current 2>/dev/null || echo "detached")
                    local changes=$(git status --porcelain 2>/dev/null | wc -l)
                    local ahead=$(git rev-list --count @{u}..HEAD 2>/dev/null || echo "0")
                    local behind=$(git rev-list --count HEAD..@{u} 2>/dev/null || echo "0")
                    cat <<EOF
  {
    "repository": "$(basename "$repo")",
    "path": "$repo",
    "branch": "$branch",
    "changes": $changes,
    "ahead": $ahead,
    "behind": $behind,
    "status": "$([ "$changes" -gt 0 ] && echo "modified" || echo "clean")"
  }
EOF
                done
                echo "]"
            } > "$export_file"
            show_success "Report JSON esportato: $export_file"
            ;;
        3)
            export_file="$CONFIG_DIR/report_${timestamp}.md"
            {
                echo "# Git Repository Manager - Report"
                echo "Generato: $(date '+%Y-%m-%d %H:%M:%S')"
        echo ""
                echo "## Repository: ${#REPOS[@]}"
                echo ""
                echo "| Repository | Branch | Modifiche | Avanti | Indietro | Stato |"
                echo "|------------|--------|-----------|--------|----------|-------|"
                for repo in "${REPOS[@]}"; do
                    cd "$repo" 2>/dev/null || continue
                    local branch=$(git branch --show-current 2>/dev/null || echo "detached")
                    local changes=$(git status --porcelain 2>/dev/null | wc -l)
                    local ahead=$(git rev-list --count @{u}..HEAD 2>/dev/null || echo "0")
                    local behind=$(git rev-list --count HEAD..@{u} 2>/dev/null || echo "0")
                    local status="OK"
                    [ "$changes" -gt 0 ] && status="MODIFICHE"
                    [ "$ahead" -gt 0 ] || [ "$behind" -gt 0 ] && status="SYNC"
                    echo "| $(basename "$repo") | $branch | $changes | $ahead | $behind | $status |"
                done
            } > "$export_file"
            show_success "Report Markdown esportato: $export_file"
            ;;
        0) return ;;
        *) show_error "Formato non valido"; return 1 ;;
    esac
    read -p $'\nInvio...'
}

view_operation_history() {
    show_header
    echo -e "${BOLD}Storico Operazioni${NC}"
    echo
    [ ! -f "$LOGS_JSON" ] || [ ! -s "$LOGS_JSON" ] && {
        show_info "Nessuna operazione registrata"
        read -p $'\nPremi Invio...'
        return
    }
    [ -f "$LOG_FILE" ] && tail -n 20 "$LOG_FILE" || show_info "Nessuna operazione trovata"
    read -p $'\nPremi Invio...'
}

view_logs() {
    show_header
    echo -e "${BOLD}Log (ultime 50 righe)${NC}"
    echo
    [ -f "$LOG_FILE" ] && tail -n 50 "$LOG_FILE" || show_info "Nessun log"
    echo
    read -p "Premi Invio per continuare... "
}

dashboard_live() {
    while true; do
        show_header
        echo -e "${BOLD}${MAGENTA}Dashboard Live${NC} ${GRAY}(Ctrl+C per uscire)${NC}"
        echo
        echo -e "${CYAN}Repository: ${GREEN}${#REPOS[@]}${NC} | ${CYAN}Aggiornato: ${GREEN}$(date '+%H:%M:%S')${NC}"
        echo
        for i in "${!REPOS[@]}"; do
            local repo="${REPOS[$i]}"
            cd "$repo" 2>/dev/null || continue
            local branch=$(git branch --show-current 2>/dev/null || echo "detached")
            local changes=$(git status --porcelain 2>/dev/null | wc -l)
            local ahead=$(git rev-list --count @{u}..HEAD 2>/dev/null || echo "0")
            local behind=$(git rev-list --count HEAD..@{u} 2>/dev/null || echo "0")
            local status="${GREEN}${CHECK}${NC}"
            [ "$changes" -gt 0 ] && status="${YELLOW}${DOT}${NC}"
            [ "$ahead" -gt 0 ] || [ "$behind" -gt 0 ] && status="$status ${CYAN}↕${NC}"
            printf "%-3s %-30s %-20s %-5s %-5s %-5s\n" \
                "$status" \
                "$(basename "$repo")" \
                "$branch" \
                "${changes}M" \
                "${ahead}↑" \
                "${behind}↓"
        done
        echo
        echo -e "${YELLOW}Legenda:${NC} M=Modifiche | ↑=Avanti | ↓=Indietro"
        echo -e "${GRAY}Aggiornamento automatico ogni 3 secondi...${NC}"
        sleep 3
    done
}

toggle_dry_run() {
    [ "$DRY_RUN" = "true" ] && {
        DRY_RUN=false
        show_success "Dry-run mode disattivato"
    } || {
        DRY_RUN=true
        show_success "Dry-run mode attivato"
    }
    sleep 1
}

show_info_screen() {
    show_header
    echo -e "${BOLD}${BRIGHT_CYAN}${STAR} Informazioni${NC}"
    echo
    show_separator
    echo
    echo -e "  ${CYAN}Versione:${NC}     ${BOLD}$VERSION${NC}"
    echo -e "  ${CYAN}Repository:${NC}   ${BOLD}${GREEN}${#REPOS[@]}${NC}"
    [ ${#INVALID_REPOS[@]} -gt 0 ] && echo -e "  ${CYAN}Invalide:${NC}     ${BOLD}${RED}${#INVALID_REPOS[@]}${NC}"
    echo
    echo -e "  ${CYAN}Config:${NC}       ${DIM}$CONFIG_FILE${NC}"
    echo -e "  ${CYAN}Log:${NC}          ${DIM}$LOG_FILE${NC}"
    echo -e "  ${CYAN}Backup:${NC}       ${DIM}$BACKUP_DIR${NC}"
    echo
    show_separator
    echo
    echo -e "  ${BOLD}Autore:${NC}       Andrea Francavilla"
    echo -e "  ${BOLD}Licenza:${NC}     MIT"
    echo
    show_separator
    echo
    echo -e "  ${BOLD}${BRIGHT_YELLOW}Funzionalità Principali:${NC}"
    echo
    echo -e "  ${GREEN}${CHECK}${NC} Gestione centralizzata di multiple repository"
    echo -e "  ${GREEN}${CHECK}${NC} Push/Pull batch con selezione multipla"
    echo -e "  ${GREEN}${CHECK}${NC} Monitoraggio real-time con dashboard live"
    echo -e "  ${GREEN}${CHECK}${NC} Scansione automatica di cartelle"
    echo -e "  ${GREEN}${CHECK}${NC} Backup automatico e logging completo"
    echo -e "  ${GREEN}${CHECK}${NC} Interfaccia user-friendly e intuitiva"
    echo -e "  ${GREEN}${CHECK}${NC} Branch protection e validazione"
    echo -e "  ${GREEN}${CHECK}${NC} Notifiche desktop e modalità CI"
    echo
    show_separator
    echo
    read -p "Premi Invio per continuare... "
}

show_help() {
    show_header
    echo -e "${BOLD}${BRIGHT_CYAN}${STAR} Guida Completa${NC}"
    echo
    show_separator
    echo
    echo -e "${BOLD}${BRIGHT_YELLOW}${DIAMOND} Operazioni Batch${NC}"
    echo
    echo -e "  ${CYAN}1. Push tutte${NC} - Esegue push su tutte le repository"
    echo -e "  ${CYAN}2. Pull tutte${NC} - Esegue pull su tutte le repository"
    echo -e "  ${CYAN}3. Push selezionate${NC} - Push solo su repository selezionate"
    echo -e "  ${CYAN}4. Pull selezionate${NC} - Pull solo su repository selezionate"
    echo -e "  ${CYAN}5. Status tutte${NC} - Mostra stato di tutte le repository"
    echo -e "  ${CYAN}6. Fetch tutte${NC} - Aggiorna riferimenti remoti"
    echo
    show_separator
    echo
    echo -e "${BOLD}${BRIGHT_YELLOW}${DIAMOND} Gestione Repository${NC}"
    echo
    echo -e "  ${CYAN}7. Singola repository${NC} - Gestisci una repository specifica"
    echo -e "  ${CYAN}8. Aggiungi${NC} - Aggiungi nuove repository"
    echo -e "  ${CYAN}9. Rimuovi${NC} - Rimuovi repository dalla lista"
    echo -e "  ${CYAN}10. Lista${NC} - Visualizza tutte le repository"
    echo -e "  ${CYAN}11. Esporta report${NC} - Esporta report in CSV/JSON/MD"
    echo
    show_separator
    echo
    echo -e "${BOLD}${BRIGHT_YELLOW}${DIAMOND} Utilità Avanzate${NC}"
    echo
    echo -e "  ${CYAN}12. Storico operazioni${NC} - Visualizza storico operazioni"
    echo -e "  ${CYAN}13. Log${NC} - Visualizza log di sistema"
    echo -e "  ${CYAN}14. Dashboard live${NC} - Monitoraggio real-time"
    echo -e "  ${CYAN}15. Dry-run mode${NC} - Simula operazioni senza modifiche"
    echo -e "  ${CYAN}16. Apri config${NC} - Apri cartella configurazione"
    echo -e "  ${CYAN}17. Info${NC} - Informazioni sul programma"
    echo -e "  ${CYAN}18. Help${NC} - Questa guida"
    echo
    show_separator
    echo
    read -p "Premi Invio per tornare al menu principale... "
}

# ────────────────────────────────────────────────────────────────────────────
#  MAIN LOOP
# ────────────────────────────────────────────────────────────────────────────

init_env_file
load_env

[ -f "$CONFIG_FILE" ] && clean_config_file 2>/dev/null || true

load_repos || initial_setup && load_repos

while true; do
    show_menu
    read -p "Scelta: " choice
    case $choice in
        1) push_all_repos ;;
        2) pull_all_repos ;;
        3) push_selected_repos ;;
        4) pull_selected_repos ;;
        5) status_all_repos ;;
        6) fetch_all_repos ;;
        7) manage_single_repo ;;
        8) add_repo; sleep 2 ;;
        9) remove_repo; sleep 2 ;;
        10) list_repos ;;
        11) export_report ;;
        12) view_operation_history ;;
        13) view_logs ;;
        14) dashboard_live ;;
        15) toggle_dry_run ;;
        16) explorer "$(cygpath -w "$CONFIG_DIR")" 2>/dev/null || show_info "Impossibile aprire la cartella" ;;
        17) show_info_screen ;;
        18) show_help ;;
        0) show_header; echo -e "${GREEN}${BOLD}${CHECK} Grazie per aver usato Git Repository Manager!${NC}"; echo; log_action "Chiusura"; exit 0 ;;
        *) show_error "Opzione non valida"; sleep 1 ;;
    esac
done
