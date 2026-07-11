# Médias de l'écran de chargement

Ce dossier contient les fichiers média affichés/joués pendant le chargement du serveur.

## Fichiers en place

| Fichier | Rôle | Statut |
|---------|------|--------|
| `background.jpg` | Image de fond plein écran (voile sombre appliqué par-dessus) | ✅ fourni |
| `music.mp3` | Musique d'attente jouée en boucle (bouton mute en bas à droite) | ✅ fourni |
| `logo.png` | Logo image (remplace le logo texte « UBUNTU RP » s'il est présent) | ⬜ optionnel |

## Remplacer un média

Gardez **exactement les mêmes noms de fichiers** puis rechargez le serveur
(`docker compose restart fivem` ou `refresh` + `ensure ubuntu-loadscreen` dans la console txAdmin).

- **Fond** : `background.jpg` — JPG paysage, idéalement **1920×1080** (le 4K marche mais alourdit
  le démarrage de la NUI ; downscaler si le chargement traîne).
- **Musique** : `music.mp3` — MP3 (ou remplacez par un OGG en adaptant la balise `<audio>` dans
  `../index.html`). Un morceau en boucle courte réduit le poids ; le fichier complet fonctionne
  aussi. Le lecteur se coupe silencieusement si le fichier est absent.
- **Logo image** (optionnel) : déposez `logo.png` (PNG transparent, ~512 px de large), **puis
  décommentez** la ligne `'html/assets/logo.png'` dans `../../fxmanifest.lua`. Sans ce fichier, le
  logo reste en texte stylé (aucune action requise).

## Icône du serveur (navigateur FiveM)

L'icône du navigateur de serveurs n'est **pas** ici : déposez un PNG **96×96** dans
`config/server-icon.png` (à la racine du dépôt) et décommentez `load_server_icon` dans
`config/server.cfg.template`. Voir ce template pour le détail.
