local Translations = {
    error = {
        ['unknown_item'] = 'Article introuvable',
        ['already_owned'] = 'Vous possédez déjà cet article',
        ['insufficient_funds'] = 'Solde %{currency} insuffisant',
        ['no_permission'] = 'Vous n\'avez pas la permission',
        ['invalid_target'] = 'Aucun joueur trouvé avec cet identifiant',
        ['invalid_amount'] = 'Montant invalide',
    },
    success = {
        ['purchased'] = 'Achat effectué : %{label} (-%{cost})',
        ['kubi_received'] = 'Vous avez reçu %{amount} (don)',
        ['kubi_granted'] = 'Vous avez crédité %{amount} au joueur %{id}',
    },
    misc = {
        ['blip_name'] = 'Boutique Premium',
        ['open_prompt'] = '[E] Ouvrir la boutique premium',
    },
}

if GetConvar('qb_locale', 'en') == 'fr' then
    Lang = Locale:new({
        phrases = Translations,
        warnOnMissing = true,
        fallbackLang = Lang,
    })
end
