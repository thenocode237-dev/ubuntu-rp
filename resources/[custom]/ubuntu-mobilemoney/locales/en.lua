local Translations = {
    error = {
        ['invalid_amount'] = 'Invalid amount',
        ['invalid_target'] = 'No customer found with this ID',
        ['self_transfer'] = 'You cannot send money to yourself',
        ['insufficient_funds'] = 'Insufficient %{provider} balance (fee: %{fee})',
        ['insufficient_cash'] = 'You do not have that much cash on you',
        ['not_near_kiosk'] = 'You must be at a %{provider} kiosk',
    },
    success = {
        ['transfer_sent'] = 'You sent %{amount} to %{name} (fee: %{fee})',
        ['transfer_received'] = 'You received %{amount} from %{name}',
        ['deposited'] = 'You deposited %{amount} into your %{provider} wallet',
        ['withdrew'] = 'You withdrew %{amount} from your %{provider} wallet',
    },
    menu = {
        ['balance'] = 'Balance: %{amount}',
        ['transfer'] = 'Send money',
        ['transfer_desc'] = 'Transfer to another customer (fee %{rate}%%)',
        ['deposit'] = 'Deposit cash',
        ['deposit_desc'] = 'Turn your cash into mobile money',
        ['withdraw'] = 'Withdraw cash',
        ['withdraw_desc'] = 'Turn mobile money into cash',
        ['close'] = 'Close',
    },
    input = {
        ['transfer_header'] = '%{provider} — transfer',
        ['target_id'] = 'Customer ID (player ID)',
        ['amount'] = 'Amount (FCFA)',
        ['deposit_header'] = '%{provider} — deposit',
        ['withdraw_header'] = '%{provider} — withdrawal',
        ['submit'] = 'Confirm',
    },
    misc = {
        ['blip_name'] = '%{provider} point',
    },
}

Lang = Lang or Locale:new({
    phrases = Translations,
    warnOnMissing = true
})
