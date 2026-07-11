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

# ox_lib se distribue aussi en release BUILDÉE (init.lua + web/build). Requise
# UNIQUEMENT par la stack Housing (ps-housing/ps-realtor), désactivée par défaut
# dans le template — mais installée/prête (cf. choix « stagé mais désactivé »).
OXLIB_VERSION="v3.38.0"
OXLIB_URL="https://github.com/overextended/ox_lib/releases/download/${OXLIB_VERSION}/ox_lib.zip"

# -----------------------------------------------------------------------------
# Ensemble cohérent de ressources, épinglé le 2026-07-10 (HEAD contemporains).
# Pour mettre à jour : changer le SHA/tag puis relancer `make resources`.
# Format : catégorie|nom|url|révision
# -----------------------------------------------------------------------------
RESOURCES=(
    "[standalone]|PolyZone|https://github.com/qbcore-framework/PolyZone|0f9003080706d61ff29b9b3db5332d407632d4df"
    "[standalone]|interact-sound|https://github.com/qbcore-framework/interact-sound|4fe7c549518efa599ee561db0648b3e671a00a04"
    "[standalone]|rpemotes-reborn|https://github.com/alberttheprince/rpemotes-reborn|834505f8c501dba794ba4c1515f84d69bb23a282"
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
    "[jobs]|qb-policejob|https://github.com/qbcore-framework/qb-policejob|4abcce96993765b9df528dd0b19147dc078ba141"
    "[jobs]|qb-ambulancejob|https://github.com/qbcore-framework/qb-ambulancejob|9d01cc938007665d3657837b3e1da89f039f38b2"
    "[jobs]|qb-mechanicjob|https://github.com/qbcore-framework/qb-mechanicjob|1d014e1ba73d21b962dd048daeea563fcc320d86"
    "[jobs]|qb-truckerjob|https://github.com/qbcore-framework/qb-truckerjob|2d27b30b638552c6c76f6deba82355e48687135b"
    # --- Stack Housing (ps-housing) : clonée/prête mais DÉSACTIVÉE dans le template
    # (bloc `ensure` commenté). freecam d'origine (glitchdetector) a disparu → fork Deltanic.
    # ps-housing est archivé (fév. 2026) mais fonctionnel ; à valider en jeu avant activation.
    "[standalone]|fivem-freecam|https://github.com/Deltanic/fivem-freecam|9b3797d7ac2a6a8c6473d3bb73d1bf86399753d8"
    "[economy]|ps-realtor|https://github.com/Project-Sloth/ps-realtor|99b92d643b70c5a19184944ab177cc9cd0b854b1"
    "[economy]|ps-housing|https://github.com/Project-Sloth/ps-housing|2.0.7"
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

# ox_lib : même modèle que oxmysql (release buildée). L'archive ox_lib.zip extrait
# ses fichiers à la racine (pas de dossier ox_lib/ englobant) → on gère les deux cas.
install_ox_lib() {
    local dest="${RES_DIR}/[standalone]/ox_lib"
    if [[ -f "${dest}/.pin" && "$(cat "${dest}/.pin")" == "${OXLIB_VERSION}" ]]; then
        log "  ox_lib déjà en ${OXLIB_VERSION} — ignoré"
        return 0
    fi
    log "  ox_lib ${OXLIB_VERSION} (release buildée)..."
    command -v unzip >/dev/null || die "unzip est requis pour ox_lib"
    local tmp
    tmp="$(mktemp -d)"
    curl -fsSL --retry 3 -o "${tmp}/ox_lib.zip" "${OXLIB_URL}" \
        || { rm -rf "${tmp}"; die "téléchargement ox_lib impossible"; }
    rm -rf "${dest}"
    mkdir -p "${RES_DIR}/[standalone]"
    unzip -qo "${tmp}/ox_lib.zip" -d "${tmp}/extract"
    mv "${tmp}/extract/ox_lib" "${dest}" 2>/dev/null || mv "${tmp}/extract" "${dest}"
    echo "${OXLIB_VERSION}" > "${dest}/.pin"
    rm -rf "${tmp}"
}

log "Installation des ressources dans ${RES_DIR}/ ..."
mkdir -p "${RES_DIR}"
install_oxmysql
install_ox_lib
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
# concession, garages, HUD, compteur taxi...). On le remplace partout par FCFA.
# Deux couches :
#  (a) motifs Lua interpolés (« $%{x} » / « $%s » / « $%d ») -> suffixe FCFA,
#      appliqués à TOUS les .lua : le motif est sans ambiguïté = toujours de la devise.
#  (b) correctifs CIBLÉS par fichier (NUI + libellés/concaténations spécifiques) :
#      chaque sed est borné à un fichier connu, donc aucun risque de casser un
#      « $ » non monétaire (motif Lua `gsub`, jQuery `$(`, template JS `${}`...).
# Naturellement idempotent (le motif disparaît après réécriture) ; silencieux si
# la ressource n'est pas (encore) installée. Note : qb-phone injecte sa devise
# côté JS -> seules ses valeurs de démo statiques sont traitées ici.
normalize_currency() {
    log "Normalisation de la devise en FCFA..."

    # (a) Chaînes Lua interpolées -> suffixe FCFA (sûr sur tous les .lua).
    if command -v perl >/dev/null; then
        find "${RES_DIR}" -name '*.lua' -print0 \
            | xargs -0 perl -i -pe 's/\$ ?%\{(\w+)\}/%{$1} FCFA/g; s/\$%s/%s FCFA/g; s/\$%d/%d FCFA/g;'
        # Montants/symboles codés en dur dans les fichiers de langue uniquement
        # (chaînes d'affichage -> pas de code, donc sûr toutes langues confondues) :
        #   « $500 » -> « 500 FCFA », « ($) » -> « (FCFA) », « Solde: $ » / « "$" » -> FCFA.
        # (\x27 = apostrophe, \x22 = guillemet : évite les soucis de quoting shell.)
        find "${RES_DIR}" -path '*/locale*/*.lua' -print0 \
            | xargs -0 perl -i -pe 's/\$(\d[\d.,]*)/$1 FCFA/g; s/\(\$\)/(FCFA)/g; s/\$([\x27\x22])/FCFA $1/g;'
    else
        log "AVERTISSEMENT : perl absent — motifs Lua interpolés laissés en « \$ »"
    fi

    # (b) Correctifs ciblés (bornés à un fichier -> sans risque).
    _cur() {  # _cur <suffixe/chemin> <expr sed> [<expr sed>...]
        local rel="$1"; shift
        local file
        file="$(find "${RES_DIR}" -path "*/${rel}" -type f 2>/dev/null | head -n1)"
        [[ -z "${file}" ]] && return 0
        local e; for e in "$@"; do sed -i "${e}" "${file}"; done
        log "  FCFA: ${rel}"
    }

    # HUD (toujours visible) : <span id="sign">$&nbsp;</span> -> FCFA (préfixe).
    _cur "qb-hud/html/index.html" 's/>\$&nbsp;</>FCFA\&nbsp;</g'

    # Banque : « $ » collé devant la valeur Vue -> suffixe FCFA.
    _cur "qb-banking/html/index.html" \
        's/>${{ formatCurrency(playerCash) }}</>{{ formatCurrency(playerCash) }} FCFA</g' \
        's/>${{ formatCurrency(account.balance) }}</>{{ formatCurrency(account.balance) }} FCFA</g'

    # Inventaire-boutique (prix supérette/magasins) : « $ » devant le prix -> suffixe FCFA.
    # (Deux sed sans apostrophe pour ne pas casser le quoting shell autour de 'other'.)
    _cur "qb-inventory/html/index.html" \
        's/<p>${{ getItemInSlot/<p>{{ getItemInSlot/g' \
        's/).price }}<\/p>/).price }} FCFA<\/p>/g'

    # Garages (prix fourrière + solde financement) : "$" -> FCFA.
    _cur "qb-garages/html/script.js" \
        's/"\$" + v.depotPrice.toFixed(0)/v.depotPrice.toFixed(0) + " FCFA"/g' \
        's/"Balance: \$" +/"Balance: FCFA " +/g'

    # Compteur taxi (bendskin) : HTML statique + valeurs live du JS ("$ " -> FCFA).
    _cur "qb-taxijob/html/meter.html" \
        's/\$ 0\.00/0.00 FCFA/g' \
        's/Total Price \$/Prix total (FCFA)/g'
    _cur "qb-taxijob/html/meter.js" 's/"\$ /"FCFA /g'

    # LegacyFuel : "~g~$" .. cost -> "~g~" .. cost .. " FCFA" (préfixe couleur conservé).
    _cur "LegacyFuel/config.lua" 's/~g~\$" \.\. Config.JerryCanCost/~g~" .. Config.JerryCanCost .. " FCFA"/g'
    _cur "LegacyFuel/source/fuel_client.lua" 's/~g~\$" \.\. Round(currentCost, 1)/~g~" .. Round(currentCost, 1) .. " FCFA"/g'

    # (Coffre société « Solde: $ » et concession « Prix: $ »/« ($) » sont couverts
    #  par la passe globale sur les fichiers de langue ci-dessus, toutes langues.)

    # Téléphone : la devise est injectée côté JS via l'entité HTML « &#36; » (= $),
    # plus quelques « "$" » (app crypto) et des valeurs de démo statiques. L'entité
    # « &#36; » ne sert QUE d'affichage monétaire dans qb-phone -> remplacement sûr
    # sur toute la ressource (banque, solde, virements, factures, crypto).
    local phone
    phone="$(find "${RES_DIR}" -path '*/qb-phone' -type d 2>/dev/null | head -n1)"
    if [[ -n "${phone}" ]] && command -v perl >/dev/null; then
        find "${phone}" \( -name '*.js' -o -name '*.html' -o -name '*.lua' \) -print0 \
            | xargs -0 perl -i -pe 's/&#36; ?/FCFA /g; s/<p>\$(\d[\d.,]*)/<p>$1 FCFA/g; s/>\$\x27/>FCFA \x27/g; s/\x27\$\x27 \.\. /\x27FCFA \x27 .. /g;'
        [[ -f "${phone}/html/js/crypto.js" ]] && sed -i 's/"\$"/"FCFA "/g' "${phone}/html/js/crypto.js"
        log "  FCFA: qb-phone (&#36; -> FCFA)"
    fi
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

# --- 6. SQL Housing (ps-housing) ----------------------------------------------
# ps-housing range son schéma dans « README - INSTALL INSTRUCTIONS/QBCore/properties.sql »
# (trop profond pour le scan générique de import_sql, et il existe une variante QBOX à
# ne PAS importer). Import dédié, idempotent via marqueur. Ne fait rien si le clone est
# absent (stack Housing non installée) ou MariaDB injoignable.
import_housing_sql() {
    local src="${RES_DIR}/[economy]/ps-housing/README - INSTALL INSTRUCTIONS/QBCore/properties.sql"
    [[ -f "${src}" ]] || return 0
    local marker="data/.ps-housing-sql-imported"
    [[ -f "${marker}" ]] && { log "Schéma ps-housing déjà importé — ignoré"; return 0; }
    local dbuser="${MYSQL_USER:-fivem}" dbpass="${MYSQL_PASSWORD:-}" db="${MYSQL_DATABASE:-fivem}"
    if ! docker compose exec -T mariadb mariadb -u"${dbuser}" -p"${dbpass}" \
            -e "SELECT 1" "${db}" >/dev/null 2>&1; then
        log "MariaDB injoignable — schéma ps-housing non importé (relancez après 'make up')."
        return 0
    fi
    log "Import du schéma ps-housing (properties.sql, variante QBCore)..."
    docker compose exec -T mariadb mariadb -u"${dbuser}" -p"${dbpass}" "${db}" < "${src}" 2>/dev/null \
        && touch "${marker}" \
        || log "  AVERTISSEMENT : import ps-housing partiel — ignoré (supprimez ${marker} pour réessayer)."
    return 0
}
import_housing_sql

log "Terminé. Ressources prêtes — (re)démarrez le serveur : make restart"
