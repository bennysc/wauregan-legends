local Data = require("src.data")

local Contraband = {}

function Contraband.init(rng)
    local state = {
        hotGoods = {},
        enforcingLandmarks = {},
        nextRotationDay = Data.contrabandRotationDays + 1,
    }
    Contraband.rotate(state, rng)
    return state
end

function Contraband.rotate(state, rng)
    -- Pick random contraband-eligible goods
    local eligible = {}
    for _, good in ipairs(Data.goods) do
        if good.contraband then
            eligible[#eligible + 1] = good.id
        end
    end

    -- Shuffle and pick
    local hotGoods = {}
    local shuffled = {}
    for _, id in ipairs(eligible) do shuffled[#shuffled + 1] = id end
    for i = #shuffled, 2, -1 do
        local j = rng:random(1, i)
        shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
    end
    for i = 1, math.min(Data.contrabandHotCount, #shuffled) do
        hotGoods[#hotGoods + 1] = shuffled[i]
    end

    -- Pick enforcing landmarks
    local landmarks = {}
    for _, lm in ipairs(Data.landmarks) do
        landmarks[#landmarks + 1] = lm.id
    end
    for i = #landmarks, 2, -1 do
        local j = rng:random(1, i)
        landmarks[i], landmarks[j] = landmarks[j], landmarks[i]
    end
    local enforcers = {}
    for i = 1, math.min(Data.contrabandEnforcerCount, #landmarks) do
        enforcers[#enforcers + 1] = landmarks[i]
    end

    state.hotGoods = hotGoods
    state.enforcingLandmarks = enforcers
    state.nextRotationDay = state.nextRotationDay + Data.contrabandRotationDays
end

function Contraband.isHot(state, goodId)
    for _, id in ipairs(state.hotGoods) do
        if id == goodId then return true end
    end
    return false
end

function Contraband.isEnforcing(state, landmarkId)
    for _, id in ipairs(state.enforcingLandmarks) do
        if id == landmarkId then return true end
    end
    return false
end

function Contraband.checkOnEntry(player, state, landmarkId, rng)
    if not Contraband.isEnforcing(state, landmarkId) then
        return { confiscated = false }
    end

    -- Check if player has any hot goods
    local hotCarried = {}
    for _, hotId in ipairs(state.hotGoods) do
        local qty = player.inventory[hotId]
        if qty and qty > 0 then
            hotCarried[#hotCarried + 1] = { id = hotId, qty = qty }
        end
    end

    if #hotCarried == 0 then
        return { confiscated = false }
    end

    -- Roll for confiscation
    local chance = Data.contrabandBaseConfiscation
    if player.items and player.items.smuggling_tarp and player.items.smuggling_tarp > 0 then
        chance = chance - Data.contrabandTarpReduction
    end

    if rng:random() < chance then
        -- Confiscated!
        local confiscatedGoods = {}
        local fine = 50
        for _, entry in ipairs(hotCarried) do
            confiscatedGoods[entry.id] = entry.qty
            player.inventory[entry.id] = nil
        end
        player.cash = math.max(0, player.cash - fine)
        return { confiscated = true, goods = confiscatedGoods, fine = fine }
    end

    return { confiscated = false, smuggled = true }
end

function Contraband.getPriceMultiplier(state, landmarkId, goodId)
    if not Contraband.isHot(state, goodId) then
        return 1.0
    end
    if Contraband.isEnforcing(state, landmarkId) then
        return Data.contrabandSmuggledMultiplier
    end
    return Data.contrabandNormalMultiplier
end

return Contraband
