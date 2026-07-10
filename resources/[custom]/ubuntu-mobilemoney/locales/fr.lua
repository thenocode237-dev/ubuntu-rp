local Translations = {
    error = {
        ['invalid_amount'] = 'Montant invalide',
        ['invalid_target'] = 'Aucun client trouvé avec cet identifiant',
        ['self_transfer'] = 'Impossible de vous envoyer de l\'argent à vous-même',
        ['insufficient_funds'] = 'Solde %{provider} insuffisant (frais : %{fee})',
        ['insufficient_cash'] = 'Vous n\'avez pas assez de liquide sur vous',
        ['not_near_kiosk'] = 'Vous devez être à un kiosque %{provider}',
    },
    success = {
        ['transfer_sent'] = 'Vous avez envoyé %{amount} à %{name} (frais : %{fee})',
        ['transfer_received'] = 'Vous avez reçu %{amount} de %{name}',
        ['deposited'] = 'Vous avez déposé %{amount} sur votre portefeuille %{provider}',
        ['withdrew'] = 'Vous avez retiré %{amount} de votre portefeuille %{provider}',
    },
    menu = {
        ['balance'] = 'Solde : %{amount}',
        ['transfer'] = 'Envoyer de l\'argent',
        ['transfer_desc'] = 'Transfert vers un autre client (frais %{rate}%%)',
        ['deposit'] = 'Déposer du liquide',
        ['deposit_desc'] = 'Convertir votre liquide en mobile money',
        ['withdraw'] = 'Retirer du liquide',
        ['withdraw_desc'] = 'Convertir du mobile money en liquide',
        ['close'] = 'Fermer',
    },
    input = {
        ['transfer_header'] = '%{provider} — transfert',
        ['target_id'] = 'Identifiant client (ID joueur)',
        ['amount'] = 'Montant (FCFA)',
        ['deposit_header'] = '%{provider} — dépôt',
        ['withdraw_header'] = '%{provider} — retrait',
        ['submit'] = 'Valider',
    },
    misc = {
        ['blip_name'] = 'Point %{provider}',
    },
}

if GetConvar('qb_locale', 'en') == 'fr' then
    Lang = Locale:new({
        phrases = Translations,
        warnOnMissing = true,
        fallbackLang = Lang,
    })
end
