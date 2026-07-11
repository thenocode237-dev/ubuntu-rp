# CLAUDE.md

Guide pour Claude Code lorsqu'il travaille dans ce dépôt.

> ⚠️ **Attention au CLAUDE.md parent.** Un `CLAUDE.md` situé dans `c:\Users\darks\Downloads\`
> décrit un **autre** projet (Caissia, une app POS Android en Kotlin). Il n'a **rien à voir**
> avec ce dépôt — ne pas suivre ses instructions ici. **Ce fichier-ci** fait foi pour `ubuntu RP`.

## Projet

**Ubuntu RP** — plateforme **Docker** pour déployer un **serveur FiveM (GTA V) de roleplay**,
100 % configurable par `.env`, reproductible et portable. Par-dessus l'infra, une **couche RP
QBCore** thématisée **société camerounaise / Afrique centrale** (franc CFA, mobile money MoMo,
moto-taxi « bendskin », maquis/marché, enseignes réelles : DOVV, HYSACAM, CFAO, Tradex…).

Documents de référence à la racine :
- [`vision_global.md`](vision_global.md) — vision produit (roadmap RP en phases).
- [`Specification_Technique_FiveM_Docker.md`](Specification_Technique_FiveM_Docker.md) — spec technique de l'infra.
- [`README.md`](README.md) — aperçu + guide rapide.
- [`DEPLOIEMENT.md`](DEPLOIEMENT.md) — manuel de configuration & déploiement (opérateur/admin).
- [`GUIDE_ADMIN.md`](GUIDE_ADMIN.md) — guide **staff** : panel `/admin`, permissions ace, dons Kubi, création de packs premium.
- [`wiki/`](wiki/) — site wiki **orienté joueur** (statique, HTML/CSS/JS).
- [`CHANGELOG.md`](CHANGELOG.md) — historique des fonctionnalités livrées.

## Build & exploitation

Tout passe par le [`Makefile`](Makefile) (`make help` liste les cibles) :

```bash
make install     # crée data/ + .env (depuis .env.example)
make up          # build + démarre la stack (fivem, mariadb, redis, adminer)
make resources   # installe la couche RP QBCore (clones épinglés + overrides + SQL) — MariaDB doit tourner
make restart     # relance le serveur pour charger les ressources
make logs        # suit les logs FiveM
make up-all      # V1 + reverse proxy + monitoring (profils V2)
make backup / make restore / make health / make update
```

**Ordre d'installation** : `make up` (démarre MariaDB) **avant** `make resources` (import SQL).
L'utilisateur est sous Windows → lancer les scripts `bash` via Git Bash / Docker Desktop.

## Architecture (Docker)

Services sur le réseau `fivem-net` ([`docker-compose.yml`](docker-compose.yml)) :

| Service | Rôle | Port hôte |
|---------|------|-----------|
| `fivem` | Serveur FiveM + txAdmin (build local `docker/fivem`) | 30120 TCP/UDP, 40120 (txAdmin) |
| `mariadb` (mariadb:11) | Base de données | interne |
| `redis` | Cache | interne |
| `adminer` | Admin SQL web | 8080 |
| `nginx` *(profil `proxy`)* | Reverse proxy | 80/443 |
| Prometheus/Grafana/Loki/Promtail/exporters *(profil `monitoring`)* | Supervision | Grafana 3000 |

**Comment l'infra est câblée (ne pas re-dériver) :**
- [`docker/fivem/entrypoint.sh`](docker/fivem/entrypoint.sh) : (1) résout le build FXServer (canal
  `recommended`/`latest` ou `FIVEM_BUILD` épinglé) via l'API changelog ; (2) télécharge + vérifie
  (`xz -t`) + extrait dans le cache persistant `data/artifacts` (idempotent via marqueur de version) ;
  (3) **génère** `config/server.cfg` depuis [`config/server.cfg.template`](config/server.cfg.template)
  par `envsubst`, puis un `sed` **supprime les directives optionnelles laissées vides**
  (`sv_enforceGameBuild`, `steam_webApiKey`, `rcon_password`, `tags`, `discord_webhook`) ; (4) démarre
  txAdmin (`TXADMIN_ENABLE=true`, défaut) ou headless (`+exec` du cfg).
- **`server.cfg` est généré** — ne jamais l'éditer à la main. Modifier `.env` ou le template.
- **En headless, le cwd doit être `/opt/fivem`** (là où `resources/` est monté), pas le dossier des
  artifacts — sinon FXServer ne trouve pas les ressources. Déjà corrigé dans l'entrypoint.
- Le Dockerfile fait `userdel -r ubuntu` avant de créer l'utilisateur `fivem` (uid 1000) : l'image
  `ubuntu:24.04` livre déjà un user en uid 1000.

## Couche RP QBCore (déjà câblée — ne pas re-dériver)

**Modèle d'installation** : [`scripts/install-resources.sh`](scripts/install-resources.sh)
(cible `make resources`, **idempotent**) clone chaque ressource officielle à une **révision épinglée
(SHA/tag)** dans `data/resources/<catégorie>/` (`[standalone]`/`[core]`/`[economy]`/`[jobs]`), recalibre
les prix véhicules en FCFA (×300), applique les **overrides**, puis importe le SQL dans MariaDB.

**Ce que le dépôt versionne vs génère :**
- ✅ [`resources/[custom]/`](resources/) — nos ressources maison, montées dans le conteneur via un
  **bind imbriqué** `./resources:/opt/fivem/resources/[ubuntu]` (voir `docker-compose.yml`).
- ✅ [`overrides/`](overrides/) — fichiers de config **complets** (pas des patches) **copiés par-dessus**
  les clones par le script : `qb-core/config.lua` (MoneyTypes + `momo`, argent de départ FCFA),
  `qb-core/shared/jobs.lua` (métiers FR/Afrique, salaires FCFA), `qb-shops/config.lua` (supérette/
  maquis/marché/boulangerie, prix FCFA), `qb-taxijob/config.lua` (moto-taxi scooter).
- ❌ `data/resources/` — **gitignoré**, rempli par le script (clones officiels).

**Points d'attention :**
- **Cohérence des pins** : les dépôts `qb-*` évoluent ensemble → épingler des refs contemporaines.
  Le tableau `RESOURCES` du script est la source de vérité ; re-run = re-pin.
- **Dépendances dures** découvertes au boot : `qb-inventory` requiert `qb-weapons`, `qb-apartments`
  requiert `qb-interior` (inclus dans l'ensemble épinglé) ; `qb-phone` requiert `qb-apartments`
  (chargé avant lui dans le template).
- **Interface joueur (touches & carte)** : `qb-hud` (HUD statut + **minimap QBCore permanente**,
  commande `menu`) et `qb-phone` (téléphone, touche `Open Phone` via `RegisterKeyMapping`, rebindable
  dans *Paramètres > Touches*) sont épinglés dans le tableau `RESOURCES`. `qb-hud` s'`ensure` juste
  après `qb-core`, `qb-phone` après `qb-banking`. Les tables `phone_*`/`player_contacts` sont fournies
  par le `qbcore.sql` importé (pas de SQL propre). Sans `qb-hud`, la minimap (et donc les blips des
  services) ne s'affichait qu'en véhicule.
- **Import SQL** : schéma agrégé `qbcore.sql` (dépôt `txAdminRecipe`, URL pinnée) + les `*.sql` des
  ressources (non-fatals, `migrate*`/`*upgrade*` exclus). Marqueur `data/.qbcore-sql-imported`
  (le supprimer force un ré-import).
- **Ajouter une ressource** = 1 ligne `catégorie|nom|url|ref` dans le script + 1 `ensure <nom>` dans
  le template (ordre : `oxmysql` → `qb-core` → le reste).
- **oxmysql** se récupère en **release buildée** (zip), pas en clone source.
- `setr qb_locale "fr"` (dans le template) active la locale FR des ressources qb-*.

### Thème RP (décisions fermes de l'utilisateur) — Cameroun / Afrique centrale
- **Monnaie franc CFA**, montants **entiers**.
- **Mobile money** : ressource [`resources/[custom]/ubuntu-mobilemoney`](resources/) — monnaie `momo`
  (déclarée dans qb-core), provider **MoMo** (à la MTN MoMo / Orange Money), commande `/momo` (solde,
  transfert entre joueurs frais 1 %, dépôt/retrait aux **points MoMo**). Logique **entièrement côté
  serveur** (les events client ne portent que des intentions).
- **Enseignes/institutions camerounaises réelles** : Police Nationale, SAMU, moto-taxi (**bendskin**),
  **HYSACAM** (propreté), **CFAO Motors** (concession), **SOCATUR**/**CRTV**/**CDC**/**CAMRAIL** (jobs),
  supermarchés **DOVV/Mahima/Santa Lucia**, stations **Tradex**, **Marché Mokolo**, maquis/tournedos,
  quartiers de Douala (Bonabéri, Ndokoti, Akwa, Bépanda).
- **Textes en français** partout.

## Ressources maison (déjà câblées — ne pas re-dériver)

Toutes dans [`resources/[custom]/`](resources/) (versionnées, montées via le bind `[ubuntu]`), même
pattern que `ubuntu-mobilemoney` : **logique 100 % serveur-authoritative**, locales fr/en, `config.lua`.

### `ubuntu-premium` — boutique premium (monnaie « Kubi »)
- **Monnaie `kubi`** = points de dons (**Kubi**), déclarée dans
  [`overrides/qb-core/config.lua`](overrides/qb-core/config.lua) (`MoneyTypes` + `DontAllowMinus`).
  **Non pay-to-win** : la boutique ne vend que du cosmétique/confort. Créditée par `/addkubi <id>
  <montant>` (**ace-gated** `god`/`admin`) ou l'**export `exports['ubuntu-premium']:AddKubi(id, montant)`**.
- **Catalogue = source de vérité serveur** (`config.lua > Config.Catalog`) : le client n'envoie que
  l'`id` ; coûts, effets et possession (`oneTime`) sont validés/appliqués côté serveur. Types :
  `bundle` (3 **starter packs** Urban/Corporate/Young = véhicule + tenue), `cosmetic` (tenue insérée
  dans `player_outfits`), `vehicle` (insert `player_vehicles`, **mods neutres**, aucune performance),
  `rank` (grade VIP → `metadata.premium.rank` + principal ace), `perk` (slots → `metadata.premium.perks`).
- Possession/état persistés dans `metadata.premium` (qb-core) ; audit dans **`ubuntu_premium_purchases`**
  (schéma `premium.sql`). NUI `/boutique` (ou PNJ + blip). ⚠️ Ajouter un article = 1 entrée dans
  `Config.Catalog` (rien d'autre).

### `ubuntu-admin` — panel de gestion des joueurs (staff)
- NUI `/admin` (keybind défaut **F6**), **gated par permissions ace** (`Config.AllowedGroups` =
  `god`/`admin`/`mod`, via `QBCore.Functions.HasPermission`). **Chaque action est revérifiée côté
  serveur** — jamais de confiance client (le client ne fait qu'afficher + exécuter les effets locaux
  poussés par le serveur : revive/heal/freeze/teleport/spectate).
- Actions : kick, **ban** (INSERT `bans` → rejet géré par qb-core au `playerConnecting`), argent
  (cash/bank/momo/**kubi** via l'export premium), job & grade (validés contre `QBCore.Shared.Jobs`),
  aller/amener (coords serveur-side OneSync), observer, réanimer/soigner/geler, annonce globale.
- **Logs Discord** de chaque action via le webhook `discord_webhook` (convar déjà dans le template).
- **Ordre de chargement** : `ubuntu-premium` **avant** `ubuntu-admin` (export `AddKubi`) — respecté
  dans [`config/server.cfg.template`](config/server.cfg.template).

### `ubuntu-loadscreen` — écran de chargement thématisé
- Ressource **NUI `loadscreen`** (pas de logique serveur, aucune dépendance) : `ensure` **en tête** du
  bloc ressources du template pour s'afficher au plus tôt. Thème Cameroun (accents drapeau, logo
  « UBUNTU RP », « Douala • Afrique centrale »), barre de progression pilotée par les events loadscreen
  FiveM, astuces RP rotatives (fr), et **musique d'attente** en boucle (bouton mute mémorisé, dégradation
  silencieuse si absente).
- **Médias** dans `html/assets/` (fournis par l'utilisateur, versionnés) : `background.jpg` (fond, voile
  sombre CSS) + `music.mp3`. `logo.png` optionnel (logo texte sinon) → décommenter sa ligne `files{}`.
  Remplacer un média = même nom de fichier + reload. Voir `html/assets/README.md`.
- **Icône serveur** (distincte du loadscreen) : PNG **96×96** dans `config/server-icon.png` +
  `load_server_icon` (commenté dans le template ; passer en chemin absolu `/opt/fivem/config/server-icon.png`
  si l'icône ne s'affiche pas sous txAdmin).

> **SQL des ressources `[custom]`** : contrairement aux clones (`data/resources`), leurs `.sql` sont
> importés par une étape dédiée de [`scripts/install-resources.sh`](scripts/install-resources.sh)
> (idempotente, `CREATE TABLE IF NOT EXISTS`, rejouée à chaque `make resources`).

## Vérification (sans client GTA)

```bash
docker compose run --rm -e TXADMIN_ENABLE=false fivem
# attendu : ~30 lignes "Started resource ..." (dont ubuntu-loadscreen, ubuntu-premium & ubuntu-admin), 0 "Couldn't start", oxmysql "connection established"
docker compose exec mariadb mariadb -ufivem -p<pass> fivem -e "SHOW TABLES;"   # players, player_vehicles, bans, ubuntu_premium_purchases...
```

Le test en jeu (création de perso, `/momo`, `/boutique`, `/admin`, achats, job moto-taxi) nécessite un vrai client FiveM.

## Wiki joueur ([`wiki/`](wiki/))

Site statique multi-pages (aucun build) : `index / demarrer / reglement / economie / metiers /
commandes / faq`, CSS partagé dans `wiki/assets/`. **Orienté joueur** : aucun secret ni détail
d'infra. Les montants/frais/métiers y reflètent la config RP — **les mettre à jour si la config change**.
Placeholders à personnaliser : adresse `adresse-du-serveur:30120` et le lien Discord.

## Conventions

- **Toute la config passe par `.env`** (secrets, gitignoré). Aucun secret en dur ; changer les
  `change-me-*` avant la prod.
- **I18n** : nouveaux textes RP en **fr** (+ en) ; le serveur tourne en locale `fr`.
- **Idempotence** : les scripts (`install-resources.sh`, `backup.sh`) doivent pouvoir être relancés.
- **CI** ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) : shellcheck (`scripts/*.sh` +
  entrypoint), hadolint, `docker compose config`, build/push GHCR, déploiement SSH optionnel.

## Follow

Mettre à jour **ce `CLAUDE.md`** ET le **[`CHANGELOG.md`](CHANGELOG.md)** à chaque changement critique
(nouvelle ressource/feature RP, changement d'infra, nouveau pin marquant).
