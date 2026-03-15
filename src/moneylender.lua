local Data = require("src.data")

local Moneylender = {}

function Moneylender.maxLoan(player, world)
    local Economy = require("src.economy")
    local netWorth = Economy.getNetWorth(player, world)
    return math.max(0, math.floor(netWorth * Data.loanMaxMultiplier))
end

function Moneylender.borrow(player, amount, world)
    if player.debt > 0 then
        return false, "Repay existing debt first"
    end
    local maxAmount = Moneylender.maxLoan(player, world)
    amount = math.min(amount, maxAmount)
    if amount <= 0 then
        return false, "Nothing to borrow"
    end
    player.debt = amount
    player.cash = player.cash + amount
    return true
end

function Moneylender.repay(player, amount)
    amount = math.min(amount, player.cash)
    amount = math.min(amount, player.debt)
    if amount <= 0 then return 0 end
    player.debt = player.debt - amount
    player.cash = player.cash - amount
    return amount
end

function Moneylender.accrueInterest(player)
    if player.debt <= 0 then return 0 end
    local interest = math.floor(player.debt * Data.loanInterestRate)
    if interest < 1 and player.debt > 0 then interest = 1 end
    player.debt = player.debt + interest
    return interest
end

function Moneylender.checkGameOver(player, world)
    if player.debt <= 0 then return false end
    local Economy = require("src.economy")
    local assets = player.cash + (player.bankBalance or 0)
    -- Include inventory value
    for goodId, qty in pairs(player.inventory) do
        for _, good in ipairs(Data.goods) do
            if good.id == goodId then
                assets = assets + math.floor((good.minPrice + good.maxPrice) / 2) * qty
                break
            end
        end
    end
    return player.debt > assets * Data.debtGameOverMultiplier
end

return Moneylender
