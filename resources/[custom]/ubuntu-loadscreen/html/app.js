/* =============================================================================
   Ubuntu RP — logique de l'écran de chargement
   - Écoute les events loadscreen FiveM (barre de progression + statut).
   - Fait tourner des astuces RP en français.
   - Gère la musique d'attente (auto-play, mute mémorisé, dégradation silencieuse).
   ========================================================================== */

(function () {
    'use strict';

    // --- Éléments -----------------------------------------------------------
    const barFill  = document.getElementById('bar-fill');
    const percent  = document.getElementById('percent');
    const status   = document.getElementById('status');
    const tipText  = document.getElementById('tip-text');
    const bgm       = document.getElementById('bgm');
    const muteBtn   = document.getElementById('mute-btn');
    const muteIcon  = document.getElementById('mute-icon');

    // --- Astuces RP (thème Cameroun / Afrique centrale) --------------------
    const TIPS = [
        "Tapez /momo pour gérer votre mobile money : solde, transfert (1 % de frais), dépôt/retrait aux points MoMo.",
        "Le bendskin (moto-taxi) est le moyen le plus rapide de circuler dans Douala. Métier accessible dès le début.",
        "Tous les prix sont en francs CFA. Gérez bien votre budget entre le marché, le maquis et le carburant.",
        "Visitez /boutique pour découvrir les avantages premium (Kubi) : cosmétiques et confort, jamais pay-to-win.",
        "Faites vos courses dans les supérettes DOVV, Mahima ou Santa Lucia, et le plein aux stations Tradex.",
        "Le Marché Mokolo regorge d'opportunités. Ouvrez l'œil sur les bons plans du jour.",
        "Un maquis, un tournedos, une ambiance : la vie nocturne de Douala vous attend à Akwa et Bonabéri.",
        "Respectez le règlement RP : incarnez votre personnage, pas de HRP inutile. Bon jeu à tous !",
        "HYSACAM garde la ville propre : le métier d'agent de propreté est rémunéré et essentiel.",
        "Besoin d'aide ? L'équipe de modération veille. Restez courtois et signalez les soucis via le Discord.",
    ];

    // --- Barre de progression ----------------------------------------------
    let displayed = 0;   // % affiché (lissé)
    let target = 0;      // % cible reçu de FiveM

    function render() {
        // Lissage : on approche progressivement la cible.
        displayed += (target - displayed) * 0.18;
        if (Math.abs(target - displayed) < 0.2) displayed = target;
        const val = Math.max(0, Math.min(100, displayed));
        barFill.style.width = val + '%';
        percent.textContent = Math.round(val) + ' %';
        requestAnimationFrame(render);
    }
    requestAnimationFrame(render);

    function setTarget(fraction) {
        // fraction attendue 0..1 (parfois 0..100 selon les builds) → normaliser.
        let pct = fraction <= 1 ? fraction * 100 : fraction;
        target = Math.max(target, pct); // jamais de retour en arrière
    }

    // --- Events loadscreen FiveM -------------------------------------------
    window.addEventListener('message', function (e) {
        const data = e.data || {};
        switch (data.eventName) {
            case 'loadProgress':
                setTarget(typeof data.loadFraction === 'number' ? data.loadFraction : 0);
                break;
            case 'startInitFunctionOrder':
                status.textContent = 'Préparation des ressources…';
                break;
            case 'initFunctionInvoking':
                if (data.name) status.textContent = 'Démarrage : ' + data.name;
                break;
            case 'startDataFileEntries':
                status.textContent = 'Chargement des données…';
                break;
            case 'performMapLoadFunction':
                status.textContent = 'Chargement de la carte…';
                break;
            case 'endInitFunctionOrder':
                status.textContent = 'Connexion en cours…';
                setTarget(1);
                break;
            default:
                break;
        }
    });

    // --- Rotation des astuces ----------------------------------------------
    let tipIndex = Math.floor(Math.random() * TIPS.length);
    function showTip() {
        tipText.textContent = TIPS[tipIndex];
        tipIndex = (tipIndex + 1) % TIPS.length;
    }
    showTip();
    setInterval(function () {
        tipText.classList.add('fade');
        setTimeout(function () {
            showTip();
            tipText.classList.remove('fade');
        }, 400);
    }, 6000);

    // --- Musique d'attente --------------------------------------------------
    const MUTE_KEY = 'ubuntu_loadscreen_muted';
    let muted = false;
    try { muted = localStorage.getItem(MUTE_KEY) === '1'; } catch (_) {}

    function applyMute() {
        bgm.muted = muted;
        muteIcon.textContent = muted ? '🔇' : '🔊';
        muteBtn.classList.toggle('muted', muted);
        muteBtn.setAttribute('aria-label', muted ? 'Activer la musique' : 'Couper la musique');
    }

    function tryPlay() {
        if (!bgm) return;
        bgm.volume = 0.45;
        applyMute();
        const p = bgm.play();
        if (p && typeof p.catch === 'function') {
            // Certains contextes exigent une interaction : on réessaie au 1er clic/touche.
            p.catch(function () {
                const resume = function () {
                    bgm.play().catch(function () {});
                    window.removeEventListener('click', resume);
                    window.removeEventListener('keydown', resume);
                };
                window.addEventListener('click', resume);
                window.addEventListener('keydown', resume);
            });
        }
    }

    if (bgm) {
        // Si le fichier est absent/illisible, on masque juste le bouton — pas d'erreur.
        bgm.addEventListener('error', function () {
            muteBtn.style.display = 'none';
        });
        muteBtn.addEventListener('click', function () {
            muted = !muted;
            try { localStorage.setItem(MUTE_KEY, muted ? '1' : '0'); } catch (_) {}
            applyMute();
            if (!muted) bgm.play().catch(function () {});
        });
        tryPlay();
    }
})();
