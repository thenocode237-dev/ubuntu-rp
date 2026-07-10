local Translations = {
    error = {
        ['unknown_item'] = 'Item not found',
        ['already_owned'] = 'You already own this item',
        ['insufficient_funds'] = 'Insufficient %{currency} balance',
        ['no_permission'] = 'You do not have permission',
        ['invalid_target'] = 'No player found with that id',
        ['invalid_amount'] = 'Invalid amount',
    },
    success = {
        ['purchased'] = 'Purchase complete: %{label} (-%{cost})',
        ['kubi_received'] = 'You received %{amount} (donation)',
        ['kubi_granted'] = 'You granted %{amount} to player %{id}',
    },
    misc = {
        ['blip_name'] = 'Premium Store',
        ['open_prompt'] = '[E] Open the premium store',
    },
}

Lang = Locale:new({
    phrases = Translations,
    warnOnMissing = true,
})
