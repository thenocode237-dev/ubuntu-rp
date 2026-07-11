local Translations = {
    menu = {
        ['locations'] = 'Find your way',
        ['locations_hint'] = 'Pick a place to set a GPS waypoint',
        ['back'] = 'Back',
        ['waypoint_set'] = 'Waypoint set to: %{label}',
        ['help_sent'] = 'Help shown in chat',
    },
}

Lang = Locale:new({
    phrases = Translations,
    warnOnMissing = true,
})
