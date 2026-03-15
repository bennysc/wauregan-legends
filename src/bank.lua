local Data = require("src.data")

local Bank = {}

function Bank.deposit(player, amount)
    amount = math.min(amount, player.cash)
    if amount <= 0 then return 0 end
    player.cash = player.cash - amount
    player.bankBalance = player.bankBalance + amount
    return amount
end

function Bank.withdraw(player, amount)
    amount = math.min(amount, player.bankBalance)
    if amount <= 0 then return 0 end
    player.bankBalance = player.bankBalance - amount
    player.cash = player.cash + amount
    return amount
end

function Bank.accrueInterest(player)
    if player.bankBalance <= 0 then return 0 end
    local interest = math.floor(player.bankBalance * Data.bankInterestRate)
    if interest < 1 and player.bankBalance > 0 then interest = 1 end
    player.bankBalance = player.bankBalance + interest
    return interest
end

return Bank
