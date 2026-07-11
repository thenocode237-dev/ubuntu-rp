local Translations = {
    menu = {
        ['locations'] = 'Se repérer en ville',
        ['locations_hint'] = 'Choisis un lieu pour poser un repère (GPS)',
        ['back'] = 'Retour',
        ['waypoint_set'] = 'Repère posé vers : %{label}',
        ['help_sent'] = 'Aide affichée dans le chat',
    },
}

if GetConvar('qb_locale', 'en') == 'fr' then
    Lang = Locale:new({
        phrases = Translations,
        warnOnMissing = true,
        fallbackLang = Lang,
    })
end
