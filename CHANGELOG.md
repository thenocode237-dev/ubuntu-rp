# Changelog

Toutes les évolutions notables d'**Ubuntu RP** (plateforme Docker FiveM + couche RP QBCore).

Format inspiré de [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/). Ce projet suit
un versionnage sémantique souple : `MAJEUR.MINEUR.CORRECTIF`.

---

## [1.5.0] — 2026-07-11 — Téléphone, carte (minimap) & touches joueur

Ajout des ressources joueur manquantes : un **téléphone** et un **HUD/minimap** QBCore, ce qui
rend disponibles les **touches utilisateur** (téléphone / carte) dans *Paramètres > Touches* de
FiveM et affiche la minimap en permanence — donc les **blips des services** deviennent visibles.

### Ajouté

- **`qb-hud`** (pin `2bc4ec3c`, 2026-05-20) — HUD de statut + **minimap QBCore permanente**
  (`DisplayRadar(true)`) et commande `menu` (réglages HUD : afficher/masquer la carte). Rend
  visibles les blips déjà créés par les services (banque, magasins, concession, garages, taxi,
  éboueur, station-service, MoMo, boutique premium). Dépend de `qb-core`.
- **`qb-phone`** (pin `6056046b`, 2026-05-20) — téléphone joueur (messages, banque, annuaire…)
  avec **touche `Open Phone`** enregistrée via `RegisterKeyMapping('phone', …)` (rebindable dans
  *Paramètres > Touches*). Dépend de `qb-core`, `qb-apartments`, `oxmysql` (déjà installés) ; les
  tables `phone_*` / `player_contacts` sont déjà fournies par le `qbcore.sql` importé (aucun SQL
  supplémentaire). Locale FR active via `setr qb_locale "fr"`.

### Modifié

- [`scripts/install-resources.sh`](scripts/install-resources.sh) — deux entrées épinglées ajoutées
  au tableau `RESOURCES` (`qb-hud`, `qb-phone`, catégorie `[core]`).
- [`config/server.cfg.template`](config/server.cfg.template) — `ensure qb-hud` juste après
  `qb-core` ; `ensure qb-phone` après `qb-banking` (donc après sa dépendance `qb-apartments`),
  avant `ubuntu-mobilemoney`.

---

## [1.4.0] — 2026-07-10 — Écran de chargement & identité serveur

Habillage du serveur aux couleurs du RP camerounais / Afrique centrale : un écran de chargement
thématisé (fond, logo, barre de progression, astuces RP, musique d'attente) et une identité de
serveur affinée dans le navigateur FiveM.

### Ajouté

- **Ressource `ubuntu-loadscreen`** — [`resources/[custom]/ubuntu-loadscreen`](resources/) :
  écran de chargement **NUI** (`loadscreen`) thématisé Cameroun (accents drapeau vert/rouge/jaune,
  logo « UBUNTU RP », sous-titre « Douala • Afrique centrale »). **Barre de progression** pilotée par
  les events loadscreen FiveM (`loadProgress`/`initFunctionInvoking`…), **astuces RP** rotatives en
  français (`/momo`, bendskin, maquis, DOVV/Tradex, `/boutique`…), **image de fond** (`assets/background.jpg`)
  avec voile sombre, et **musique d'attente** en boucle (`assets/music.mp3`) avec bouton mute mémorisé
  (`localStorage`) et dégradation silencieuse si le fichier manque. Emplacement `logo.png` optionnel
  (logo texte par défaut) documenté dans [`assets/README.md`](resources/).
- **Icône serveur** — directive `load_server_icon` (commentée) dans
  [`config/server.cfg.template`](config/server.cfg.template) : déposer un PNG 96×96 dans
  `config/server-icon.png` puis décommenter.

### Modifié

- [`config/server.cfg.template`](config/server.cfg.template) — `ensure ubuntu-loadscreen` en tête du
  bloc ressources (affichage au plus tôt) + bloc `load_server_icon` documenté.
- [`.env`](.env) / [`.env.example`](.env.example) — `SERVER_DESCRIPTION` (« Roleplay camerounais •
  Douala • FCFA, MoMo, bendskin, maquis • Afrique centrale ») et `SV_TAGS`
  (`… afrique, cameroun, qbcore`) affinés.

---

## [1.3.0] — 2026-07-10 — Boutique premium (Kubi) & panel de gestion des joueurs

Deux briques de la roadmap [`vision_global.md`](vision_global.md) / du guide FiveM : **Phase 14 —
Monétisation** (boutique premium non pay-to-win) et **Phase 12 — Administration** (UI de gestion des
joueurs). Deux nouvelles ressources maison dans [`resources/[custom]`](resources/), logique
**serveur-authoritative**, NUI au **design épuré style Apple** (accent `#b71540`), locales fr/en.

### Ajouté

- **Monnaie premium « Kubi »** — nouveau type d'argent qb-core `kubi` (points de dons, hors économie
  RP, non pay-to-win) dans [`overrides/qb-core/config.lua`](overrides/qb-core/config.lua). Créditée par
  un admin (`/addkubi <id> <montant>`, ace-gated) ou l'export `ubuntu-premium:AddKubi`.
- **Ressource `ubuntu-premium`** (boutique premium) — [`resources/[custom]/ubuntu-premium`](resources/) :
  storefront **NUI** (`/boutique` ou PNJ « Boutique Premium » + blip). Catalogue **serveur-authoritative**
  (le client n'envoie que l'`id`, coûts/possession validés serveur, achats `oneTime` idempotents) :
  **3 starter packs** (Urban / Corporate / Young = transport + tenue), **cosmétiques** (tenues via la
  garde-robe `player_outfits`), **véhicules cosmétiques** (insert `player_vehicles`, sans performance),
  **grade donateur VIP/VIP+**, **confort** (slots perso/garage en métadonnée). Journal d'audit
  `ubuntu_premium_purchases`.
- **Ressource `ubuntu-admin`** (gestion des joueurs) — [`resources/[custom]/ubuntu-admin`](resources/) :
  panel **NUI** (`/admin`, défaut **F6**) **gated par permissions ace** (`god`/`admin`/`mod`), chaque
  action **revérifiée côté serveur**. Liste des joueurs en ligne (identité, métier, argent, ping) + actions :
  **kick, ban** (table `bans`, rejet géré par qb-core à la reconnexion), **argent** (cash/bank/momo/kubi),
  **job & grade**, **téléportation** (aller/amener), **observation**, **réanimer/soigner/geler**,
  **créditer des Kubi**, **annonce globale**. **Logs Discord** de chaque action (webhook `discord_webhook`).

### Modifié

- [`config/server.cfg.template`](config/server.cfg.template) — `ensure ubuntu-premium` puis
  `ensure ubuntu-admin` (ordre : premium avant admin pour l'export `AddKubi`).
- [`scripts/install-resources.sh`](scripts/install-resources.sh) — importe désormais aussi le SQL des
  ressources `resources/[custom]/**/*.sql` (idempotent, `CREATE TABLE IF NOT EXISTS`).
- [`wiki/`](wiki/) — `commandes` (`/boutique`) et `economie` (section **Kubi** / boutique premium /
  non pay-to-win).

---

## [1.2.0] — 2026-07-10 — Couche RP QBCore (thème Cameroun / Afrique centrale)

Ajout d'un serveur RP **jouable** par-dessus l'infrastructure Docker (phases 1 & 2 de la roadmap
[`vision_global.md`](vision_global.md) §10) : framework, identité/personnage, inventaire, argent,
métiers civils, véhicules et logement — thématisé société camerounaise / Afrique centrale, avec de
vraies enseignes de référence (DOVV, HYSACAM, CFAO Motors, Tradex, MoMo…).

### Ajouté

- **Installateur de ressources** — [`scripts/install-resources.sh`](scripts/install-resources.sh)
  (cible `make resources`), **idempotent** : clone ~24 ressources QBCore officielles à des
  **révisions épinglées (SHA/tag)** dans `data/resources/`, applique les overrides, recalibre les
  prix véhicules en FCFA, importe le schéma SQL dans MariaDB.
- **Framework QBCore** — qb-core + inventaire, banque, commerces, concessionnaire, garages, clés de
  véhicule, carburant (LegacyFuel), multi-personnages, logement (apartments), vêtements, météo,
  primitives UI (menu/input/target), gestion d'entreprise, etc.
- **Ressource maison `ubuntu-mobilemoney`** — [`resources/[custom]/ubuntu-mobilemoney`](resources/) :
  portefeuille **mobile money MoMo** (à la manière de MTN MoMo / Orange Money, monnaie `momo`),
  commande **`/momo`** (solde, transfert entre joueurs avec **frais de 1 %**, dépôt/retrait de liquide
  aux **points MoMo** avec blips sur la carte). Logique **entièrement côté serveur**, locales fr/en.
- **Overrides thématiques** — [`overrides/`](overrides/) (copiés par-dessus les clones) :
  - **Franc CFA** partout, montants entiers ; argent de départ 25 000 cash / 75 000 banque /
    10 000 momo ; prix véhicules recalibrés (×300, arrondi 5 000 FCFA).
  - **Métiers camerounais** : Police Nationale, SAMU, **Moto-taxi (Bendskin)**, **HYSACAM**
    (propreté), **CFAO Motors** (concession), **SOCATUR**/**CRTV**/**CDC**/**CAMRAIL**, garages de
    quartier (Bonabéri, Ndokoti, Bépanda…)… (grades & salaires en FCFA).
  - **Commerces (enseignes réelles)** : supermarchés **DOVV / Mahima / Santa Lucia / Casino**,
    stations **Tradex / Total / Neptune Oil / Bocom**, **maquis & tournedos**, **Marché Mokolo**,
    **Boulangerie Saker**, **Quincaillerie Quifeurou**, prix FCFA.
- **Textes en français** — `setr qb_locale "fr"` active la locale FR des ressources qb-*.
- **Wiki joueur** — [`wiki/`](wiki/) : site statique multi-pages (accueil, bien démarrer, règlement,
  économie & mobile money, métiers, commandes, FAQ) au thème savane, responsive, sans build.
- **Manuel de déploiement** — [`DEPLOIEMENT.md`](DEPLOIEMENT.md) : guide opérateur/admin pas à pas
  (prérequis, clés, installation, `.env`, couche RP, txAdmin, sécurité/UFW, dépannage).
- **`CLAUDE.md`** (guidage projet) et **`CHANGELOG.md`** (ce fichier).

### Modifié

- [`config/server.cfg.template`](config/server.cfg.template) — bloc `ensure` **ordonné** des
  ressources RP, convars (`qb_locale`, `locale`, `UseTarget`, `discord_webhook`), `add_ace` qb-core.
- [`.env.example`](.env.example) — nouvelle variable `DISCORD_WEBHOOK`.
- [`docker-compose.yml`](docker-compose.yml) — bind imbriqué `./resources:/opt/fivem/resources/[ubuntu]`
  pour monter les ressources maison versionnées.
- [`Makefile`](Makefile) — cible `resources` ; `make install` rappelle de lancer `make resources`.
- [`README.md`](README.md) — section « Couche RP (QBCore) » + roadmap mise à jour.

### Corrigé

- **Build de l'image** — l'image ne se construisait plus : `ubuntu:24.04` fournit déjà un utilisateur
  en uid 1000. Ajout de `userdel -r ubuntu` dans [`docker/fivem/Dockerfile`](docker/fivem/Dockerfile).
- **Démarrage headless** — en mode `TXADMIN_ENABLE=false`, FXServer était lancé depuis le dossier des
  artifacts et ne trouvait pas `resources/`. Le cwd est désormais `/opt/fivem`
  ([`entrypoint.sh`](docker/fivem/entrypoint.sh)).
- **Dépendances QBCore** — ajout de `qb-interior` (requis par qb-apartments) et `qb-weapons` (requis
  par qb-inventory), sans quoi ces ressources refusaient de démarrer.
- **Import SQL** — les scripts de migration (`migrate.sql`) et les `.sql` déjà couverts par le schéma
  agrégé sont désormais ignorés proprement (imports non-fatals) au lieu de faire échouer l'installation.

---

## [1.1.0] — Reverse proxy, monitoring & CI/CD (V2)

Services d'exploitation avancés, activables à la demande via des **profils Compose** (le démarrage
par défaut ne lance que la V1).

### Ajouté

- **Reverse proxy Nginx** (profil `proxy`) — point d'entrée HTTP unique, vhosts par nom d'hôte
  (défaut → txAdmin, `grafana.local` → Grafana, `adminer.local` → Adminer), bloc TLS en commentaire.
  Le trafic jeu (30120) reste direct.
- **Monitoring** (profil `monitoring`) — Prometheus + node-exporter + cAdvisor (métriques),
  Loki + Promtail (logs), **Grafana** avec sources de données et dashboard « Conteneurs »
  auto-provisionnés.
- **CI/CD** — [`.github/workflows/ci.yml`](.github/workflows/ci.yml) : lint (shellcheck, hadolint,
  `compose config`) → build & push de l'image vers **GHCR** → déploiement SSH optionnel.
- **Optimisation de l'image** — `.dockerignore`, `--no-install-recommends`, artifacts téléchargés au
  runtime (image de base légère).
- Cibles `make up-all`, `make proxy`, `make monitoring`.

---

## [1.0.0] — Plateforme Docker FiveM (V1)

Socle : déploiement d'un serveur FiveM reproductible, configurable exclusivement par `.env`.

### Ajouté

- **Orchestration Docker Compose** — services `fivem` (build local), `mariadb:11`, `redis:7`,
  `adminer`, réseau dédié `fivem-net`, healthchecks et politiques de redémarrage.
- **Conteneur FiveM** — [`docker/fivem`](docker/fivem/) : téléchargement automatique des artifacts
  FXServer (canal `recommended`/`latest` ou build épinglé), vérification d'intégrité, extraction en
  cache persistant, support **txAdmin** et mode **headless**.
- **Génération de `server.cfg`** — via `envsubst` depuis [`config/server.cfg.template`](config/server.cfg.template),
  nettoyage des directives optionnelles vides.
- **Configuration par `.env`** — [`.env.example`](.env.example) : identité serveur, licence, ports,
  txAdmin, MariaDB, Redis, OneSync, build GTA, fuseau horaire.
- **Persistance** — tout l'état sous `data/` (bind mounts) : resources, txData, database, cache, logs,
  artifacts, backups. Reconstruction sans perte.
- **Sauvegarde & restauration** — [`scripts/backup.sh`](scripts/backup.sh) / [`scripts/restore.sh`](scripts/restore.sh)
  (dump MariaDB + fichiers, compression, rotation `BACKUP_RETENTION`).
- **Makefile & documentation** — cibles `install/up/down/restart/logs/shell/update/backup/restore/
  health/ps`, README.

---

[1.3.0]: #130--2026-07-10--boutique-premium-kubi--panel-de-gestion-des-joueurs
[1.2.0]: #120--2026-07-10--couche-rp-qbcore-thème-cameroun--afrique-centrale
[1.1.0]: #110--reverse-proxy-monitoring--cicd-v2
[1.0.0]: #100--plateforme-docker-fivem-v1
