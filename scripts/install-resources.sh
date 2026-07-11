#!/usr/bin/env bash
#
# Installation de la couche RP QBCore (vision §3/§7, roadmap phases 1+2) :
#   1. clone chaque ressource officielle à une révision ÉPINGLÉE dans
#      data/resources/<catégorie>/ (idempotent : re-run = re-pin) ;
#   2. recalibre les prix véhicules en FCFA (qb-core/shared/vehicles.lua) ;
#   3. copie les overrides thématisés (overrides/) par-dessus les clones ;
#   4. importe le schéma SQL dans MariaDB si la stack tourne.
#
# Le dépôt git du projet ne versionne QUE overrides/ et resources/[custom] ;
# tout ce que ce script télécharge vit dans data/resources (gitignoré).
#
set -euo pipefail

cd "$(dirname "$0")/.."   # racine du projet

log() { echo "[resources] $*"; }
die() { echo "[resources] ERREUR : $*" >&2; exit 1; }

# Charge .env sans l'exécuter (les valeurs peuvent contenir des espaces).
load_env() {
    [[ -f .env ]] || return 0
    local key val
    while IFS='=' read -r key val; do
        [[ "${key}" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || continue
        export "${key}=${val}"
    done < <(grep -v '^[[:space:]]*#' .env | grep '=')
}
load_env

RES_DIR="data/resources"
SQL_MARKER="data/.qbcore-sql-imported"

# Multiplicateur prix véhicules : dollars GTA -> FCFA (arrondi aux 5 000).
VEHICLE_PRICE_FACTOR=300
VEHICLE_PRICE_MARKER="-- UBUNTU-RP: prix recalibres en FCFA"

# SQL agrégé officiel (players, apartments, player_vehicles, bank_accounts...).
QBCORE_SQL_URL="https://raw.githubusercontent.com/qbcore-framework/txAdminRecipe/9f39a22c76a43933739c5d3d7a2a75968e5632ab/qbcore.sql"

# oxmysql se distribue en release BUILDÉE (le clone source n'a pas de dist/).
OXMYSQL_VERSION="v2.9.1"
OXMYSQL_URL="https://github.com/overextended/oxmysql/releases/download/${OXMYSQL_VERSION}/oxmysql.zip"

# -----------------------------------------------------------------------------
# Ensemble cohérent de ressources, épinglé le 2026-07-10 (HEAD contemporains).
# Pour mettre à jour : changer le SHA/tag puis relancer `make resources`.
# Format : catégorie|nom|url|révision
# -----------------------------------------------------------------------------
RESOURCES=(
    "[standalone]|PolyZone|https://github.com/qbcore-framework/PolyZone|0f9003080706d61ff29b9b3db5332d407632d4df"
    "[standalone]|interact-sound|https://github.com/qbcore-framework/interact-sound|4fe7c549518efa599ee561db0648b3e671a00a04"
    "[core]|qb-core|https://github.com/qbcore-framework/qb-core|37d3b84866b05b2f204a8d75cc4cc515cee8f174"
    "[core]|qb-multicharacter|https://github.com/qbcore-framework/qb-multicharacter|772d5eb13cfceb2bec887539845d42a6c7501a04"
    "[core]|qb-spawn|https://github.com/qbcore-framework/qb-spawn|8c39fb621812309ca3f8ea2a427455c63e4dfeeb"
    "[core]|qb-clothing|https://github.com/qbcore-framework/qb-clothing|3be67991fe8d0abf47d57624630781dd153e51bd"
    "[core]|qb-apartments|https://github.com/qbcore-framework/qb-apartments|51d3cfc58566e3705df8aae0b40d89ce04df4dcf"
    "[core]|qb-weathersync|https://github.com/qbcore-framework/qb-weathersync|305a8fc394e4c0701d655f76897de8f149e3688c"
    "[core]|qb-smallresources|https://github.com/qbcore-framework/qb-smallresources|ca02f32084210936d4bc79061bba5b2d7ee685bf"
    "[core]|qb-menu|https://github.com/qbcore-framework/qb-menu|fe2774f1b8213df314a93d500e2f89456d420db7"
    "[core]|qb-input|https://github.com/qbcore-framework/qb-input|6daa6a2925b446847555fa28df4512015121d90b"
    "[core]|qb-target|https://github.com/qbcore-framework/qb-target|7a34144b2b4bb6fe3feb7254f6bb95dd820ffd31"
    "[core]|qb-interior|https://github.com/qbcore-framework/qb-interior|f1227e533666c0ce55ce9dfab905512da6da9ea3"
    "[core]|qb-weapons|https://github.com/qbcore-framework/qb-weapons|bcce86cecf006ce028c19bad8f51682a6d17815a"
    "[core]|qb-inventory|https://github.com/qbcore-framework/qb-inventory|5edddc339c87b9099c8f4f6f493f61d0916716ec"
    "[core]|qb-hud|https://github.com/qbcore-framework/qb-hud|2bc4ec3c9579fa3bad5591cfd0be8faa5bece355"
    "[core]|qb-phone|https://github.com/qbcore-framework/qb-phone|6056046b0f5ecd2e124aea98adf277efac1c92e8"
    "[economy]|qb-banking|https://github.com/qbcore-framework/qb-banking|2181635bfb4449e21c755ec42360ff410d97b5f9"
    "[economy]|qb-shops|https://github.com/qbcore-framework/qb-shops|8f912065280fe7d09a17e8ea993b8dd55983cefd"
    "[economy]|qb-vehicleshop|https://github.com/qbcore-framework/qb-vehicleshop|e6e7a3bee0b037870f61b4981f0d9685722588c4"
    "[economy]|qb-management|https://github.com/qbcore-framework/qb-management|326470f17b6687ed2c2b7be04fe4015c010dee56"
    "[jobs]|qb-garages|https://github.com/qbcore-framework/qb-garages|a7c974b45b90b3c799bec250f6852d90332501bc"
    "[jobs]|qb-vehiclekeys|https://github.com/qbcore-framework/qb-vehiclekeys|8493d25c37e1301c7978d1f9ab6f875e32d90984"
    "[jobs]|LegacyFuel|https://github.com/InZidiuz/LegacyFuel|a168ec5b454fc0dcda9804390ba855138dcac2b6"
    "[jobs]|qb-taxijob|https://github.com/qbcore-framework/qb-taxijob|2dadaf64c99a2dbb11427650b2e3b08a75b696ae"
    "[jobs]|qb-garbagejob|https://github.com/qbcore-framework/qb-garbagejob|3d8e544163daa40480a2dae9ebf5518302de8ef4"
)

command -v git >/dev/null || die "git est requis"
command -v curl >/dev/null || die "curl est requis"

# --- 1. Clonage épinglé (idempotent via marqueur .pin) ------------------------
fetch_pinned() {
    local category="$1" name="$2" url="$3" ref="$4"
    local dest="${RES_DIR}/${category}/${name}"

    if [[ -f "${dest}/.pin" && "$(cat "${dest}/.pin")" == "${ref}" ]]; then
        log "  ${name} déjà à ${ref:0:10} — ignoré"
        return 0
    fi

    log "  ${name} @ ${ref:0:10}..."
    rm -rf "${dest}"
    mkdir -p "${dest}"
    git init -q "${dest}"
    git -C "${dest}" remote add origin "${url}"
    git -C "${dest}" fetch -q --depth 1 origin "${ref}" \
        || die "fetch impossible : ${name} @ ${ref} (${url})"
    git -C "${dest}" checkout -q FETCH_HEAD
    rm -rf "${dest}/.git"                      # on ne garde que les fichiers
    echo "${ref}" > "${dest}/.pin"
}

install_oxmysql() {
    local dest="${RES_DIR}/[standalone]/oxmysql"
    if [[ -f "${dest}/.pin" && "$(cat "${dest}/.pin")" == "${OXMYSQL_VERSION}" ]]; then
        log "  oxmysql déjà en ${OXMYSQL_VERSION} — ignoré"
        return 0
    fi
    log "  oxmysql ${OXMYSQL_VERSION} (release buildée)..."
    command -v unzip >/dev/null || die "unzip est requis pour oxmysql"
    local tmp
    tmp="$(mktemp -d)"
    curl -fsSL --retry 3 -o "${tmp}/oxmysql.zip" "${OXMYSQL_URL}" \
        || { rm -rf "${tmp}"; die "téléchargement oxmysql impossible"; }
    rm -rf "${dest}"
    mkdir -p "${RES_DIR}/[standalone]"
    unzip -qo "${tmp}/oxmysql.zip" -d "${tmp}/extract"
    # L'archive contient un dossier racine oxmysql/.
    mv "${tmp}/extract/oxmysql" "${dest}" 2>/dev/null || mv "${tmp}/extract" "${dest}"
    echo "${OXMYSQL_VERSION}" > "${dest}/.pin"
    rm -rf "${tmp}"
}

log "Installation des ressources dans ${RES_DIR}/ ..."
mkdir -p "${RES_DIR}"
install_oxmysql
for entry in "${RESOURCES[@]}"; do
    IFS='|' read -r category name url ref <<< "${entry}"
    fetch_pinned "${category}" "${name}" "${url}" "${ref}"
done

# --- 2. Prix véhicules en FCFA ------------------------------------------------
recalibrate_vehicle_prices() {
    local file="${RES_DIR}/[core]/qb-core/shared/vehicles.lua"
    [[ -f "${file}" ]] || { log "vehicles.lua introuvable — recalibrage sauté"; return 0; }
    if grep -qF -- "${VEHICLE_PRICE_MARKER}" "${file}"; then
        log "Prix véhicules déjà en FCFA — ignoré"
        return 0
    fi
    if command -v perl >/dev/null; then
        log "Recalibrage des prix véhicules en FCFA (x${VEHICLE_PRICE_FACTOR}, arrondi 5 000)..."
        VPF="${VEHICLE_PRICE_FACTOR}" perl -i -pe \
            's/\b(price\s*=\s*)(\d+)/$1 . (int($2 * $ENV{VPF} \/ 5000 + 0.5) || 1) * 5000/ge' \
            "${file}"
        sed -i "1i ${VEHICLE_PRICE_MARKER} (x${VEHICLE_PRICE_FACTOR})" "${file}"
    else
        log "AVERTISSEMENT : perl absent — prix véhicules laissés en dollars GTA"
    fi
}
recalibrate_vehicle_prices

# --- 3. Overrides thématisés (Cameroun / Afrique centrale, FCFA, locale fr) ---
apply_overrides() {
    [[ -d overrides ]] || return 0
    local src name target
    for src in overrides/*/; do
        name="$(basename "${src}")"
        target="$(find "${RES_DIR}" -mindepth 2 -maxdepth 2 -type d -name "${name}" | head -n1)"
        if [[ -z "${target}" ]]; then
            log "AVERTISSEMENT : override '${name}' sans ressource installée — ignoré"
            continue
        fi
        log "  override ${name} -> ${target}"
        cp -r "${src}." "${target}/"
    done
}
log "Application des overrides..."
apply_overrides

# --- 3b. Devise en FCFA -------------------------------------------------------
# Les ressources QBCore affichent le symbole « $ » (salaire, banque, armurerie,
# magasins...). On réécrit les motifs de devise dans les chaînes Lua en suffixe
# « FCFA ». Naturellement idempotent (le motif disparaît après réécriture) et
# sans risque pour le NUI (on ne touche pas au JS `${...}`).
normalize_currency() {
    if ! command -v perl >/dev/null; then
        log "AVERTISSEMENT : perl absent — devise laissée en « \$ »"
        return 0
    fi
    log "Normalisation de la devise en FCFA (\$%{value} -> %{value} FCFA)..."
    # -0777 non nécessaire : substitutions ligne à ligne.
    find "${RES_DIR}" -name '*.lua' -print0 \
        | xargs -0 perl -i -pe 's/\$%\{value\}/%{value} FCFA/g; s/\$%s/%s FCFA/g; s/\$%d/%d FCFA/g;'
}
normalize_currency

# --- 4. Import SQL (si la stack tourne) ---------------------------------------
import_sql() {
    if [[ -f "${SQL_MARKER}" ]]; then
        log "Schéma SQL déjà importé (${SQL_MARKER} présent) — ignoré"
        return 0
    fi
    if ! docker compose exec -T mariadb mariadb -u root -p"${MYSQL_ROOT_PASSWORD:-}" \
            -e "SELECT 1" "${MYSQL_DATABASE:-fivem}" >/dev/null 2>&1; then
        log "MariaDB injoignable — lancez 'make up' puis relancez 'make resources' pour importer le SQL."
        return 0
    fi

    log "Import du schéma QBCore (txAdminRecipe)..."
    local tmp
    tmp="$(mktemp)"
    curl -fsSL --retry 3 -o "${tmp}" "${QBCORE_SQL_URL}" || die "téléchargement qbcore.sql impossible"
    docker compose exec -T mariadb mariadb -u root -p"${MYSQL_ROOT_PASSWORD}" \
        "${MYSQL_DATABASE}" < "${tmp}"
    rm -f "${tmp}"

    # SQL additionnels livrés par les ressources clonées. Non-fatals : le schéma
    # agrégé ci-dessus fait foi, et ces fichiers se recoupent avec lui (ALTER /
    # CREATE déjà appliqués). Les scripts de MIGRATION (reprise d'anciennes
    # tables) sont exclus : ils échouent sur une base neuve.
    local f
    while IFS= read -r f; do
        log "  import $(basename "$(dirname "${f}")")/$(basename "${f}")"
        docker compose exec -T mariadb mariadb -u root -p"${MYSQL_ROOT_PASSWORD}" \
            "${MYSQL_DATABASE}" < "${f}" 2>/dev/null \
            || log "  AVERTISSEMENT : import partiel (déjà couvert par le schéma agrégé) — ignoré"
    done < <(find "${RES_DIR}" -mindepth 3 -maxdepth 3 -name '*.sql' \
                  ! -name 'migrate*' ! -iname '*upgrade*' | sort)

    touch "${SQL_MARKER}"
    log "SQL importé (supprimez ${SQL_MARKER} pour forcer un ré-import)."
}
import_sql

# --- 5. SQL des ressources maison ([custom]) ----------------------------------
# Nos ressources versionnées (resources/[custom]) portent leurs propres schémas
# (ex. ubuntu-premium/premium.sql). Contrairement aux clones, elles ne vivent pas
# dans data/resources : on les importe ici. Idempotent (CREATE TABLE IF NOT EXISTS),
# donc rejoué à chaque `make resources` sans marqueur — couvre l'ajout d'une
# nouvelle ressource custom sur une install existante.
import_custom_sql() {
    [[ -d "resources/[custom]" ]] || return 0
    # On importe avec l'utilisateur applicatif (privilèges suffisants sur la base
    # du serveur : les schémas custom ne touchent que celle-ci) plutôt que root —
    # plus robuste (le mot de passe root du volume peut différer du .env).
    local dbuser="${MYSQL_USER:-fivem}" dbpass="${MYSQL_PASSWORD:-}" db="${MYSQL_DATABASE:-fivem}"
    if ! docker compose exec -T mariadb mariadb -u"${dbuser}" -p"${dbpass}" \
            -e "SELECT 1" "${db}" >/dev/null 2>&1; then
        log "MariaDB injoignable — SQL des ressources [custom] non importé (relancez après 'make up')."
        return 0
    fi
    local f found=0
    while IFS= read -r f; do
        found=1
        log "  import [custom] $(basename "$(dirname "${f}")")/$(basename "${f}")"
        docker compose exec -T mariadb mariadb -u"${dbuser}" -p"${dbpass}" \
            "${db}" < "${f}" 2>/dev/null \
            || log "  AVERTISSEMENT : import [custom] partiel — ignoré"
    done < <(find "resources/[custom]" -mindepth 2 -maxdepth 2 -name '*.sql' | sort)
    [[ "${found}" -eq 1 ]] && log "SQL des ressources [custom] importé (idempotent)."
    return 0
}
import_custom_sql

log "Terminé. Ressources prêtes — (re)démarrez le serveur : make restart"
