local Json = {}

local function escapeString(value)
    local replacements = {
        ['\\'] = '\\\\',
        ['"'] = '\\"',
        ['\b'] = '\\b',
        ['\f'] = '\\f',
        ['\n'] = '\\n',
        ['\r'] = '\\r',
        ['\t'] = '\\t',
    }

    return value:gsub('[%z\1-\31\\"]', function(char)
        return replacements[char] or string.format("\\u%04x", char:byte())
    end)
end

local function isArray(value)
    local max = 0
    local count = 0
    for key in pairs(value) do
        if type(key) ~= "number" then
            return false
        end
        if key > max then
            max = key
        end
        count = count + 1
    end
    return max == count
end

function Json.encode(value)
    local valueType = type(value)
    if valueType == "nil" then
        return "null"
    elseif valueType == "number" or valueType == "boolean" then
        return tostring(value)
    elseif valueType == "string" then
        return '"' .. escapeString(value) .. '"'
    elseif valueType == "table" then
        if isArray(value) then
            local items = {}
            for index = 1, #value do
                items[#items + 1] = Json.encode(value[index])
            end
            return "[" .. table.concat(items, ",") .. "]"
        end

        local keys = {}
        for key in pairs(value) do
            keys[#keys + 1] = key
        end
        table.sort(keys, function(a, b)
            return tostring(a) < tostring(b)
        end)

        local items = {}
        for _, key in ipairs(keys) do
            items[#items + 1] = Json.encode(tostring(key)) .. ":" .. Json.encode(value[key])
        end
        return "{" .. table.concat(items, ",") .. "}"
    end

    error("Unsupported JSON value: " .. valueType)
end

local function decodeError(index, message)
    error("JSON decode error at " .. index .. ": " .. message)
end

local function skipWhitespace(text, index)
    while true do
        local char = text:sub(index, index)
        if char == "" then
            return index
        end
        if char ~= " " and char ~= "\n" and char ~= "\r" and char ~= "\t" then
            return index
        end
        index = index + 1
    end
end

local parseValue

local function parseString(text, index)
    index = index + 1
    local chars = {}

    while true do
        local char = text:sub(index, index)
        if char == "" then
            decodeError(index, "unterminated string")
        elseif char == '"' then
            return table.concat(chars), index + 1
        elseif char == "\\" then
            local esc = text:sub(index + 1, index + 1)
            local map = {
                ['"'] = '"',
                ['\\'] = '\\',
                ['/'] = '/',
                ['b'] = '\b',
                ['f'] = '\f',
                ['n'] = '\n',
                ['r'] = '\r',
                ['t'] = '\t',
            }

            if map[esc] then
                chars[#chars + 1] = map[esc]
                index = index + 2
            elseif esc == "u" then
                local hex = text:sub(index + 2, index + 5)
                chars[#chars + 1] = utf8.char(tonumber(hex, 16))
                index = index + 6
            else
                decodeError(index, "bad escape sequence")
            end
        else
            chars[#chars + 1] = char
            index = index + 1
        end
    end
end

local function parseNumber(text, index)
    local startIndex = index
    while text:sub(index, index):match("[%d%+%-%.eE]") do
        index = index + 1
    end
    local value = tonumber(text:sub(startIndex, index - 1))
    if value == nil then
        decodeError(startIndex, "invalid number")
    end
    return value, index
end

local function parseLiteral(text, index, literal, value)
    if text:sub(index, index + #literal - 1) ~= literal then
        decodeError(index, "expected " .. literal)
    end
    return value, index + #literal
end

local function parseArray(text, index)
    index = index + 1
    local result = {}
    index = skipWhitespace(text, index)

    if text:sub(index, index) == "]" then
        return result, index + 1
    end

    while true do
        local value
        value, index = parseValue(text, index)
        result[#result + 1] = value
        index = skipWhitespace(text, index)

        local char = text:sub(index, index)
        if char == "]" then
            return result, index + 1
        elseif char ~= "," then
            decodeError(index, "expected ',' or ']'")
        end

        index = skipWhitespace(text, index + 1)
    end
end

local function parseObject(text, index)
    index = index + 1
    local result = {}
    index = skipWhitespace(text, index)

    if text:sub(index, index) == "}" then
        return result, index + 1
    end

    while true do
        if text:sub(index, index) ~= '"' then
            decodeError(index, "expected string key")
        end

        local key
        key, index = parseString(text, index)
        index = skipWhitespace(text, index)
        if text:sub(index, index) ~= ":" then
            decodeError(index, "expected ':'")
        end

        index = skipWhitespace(text, index + 1)
        result[key], index = parseValue(text, index)
        index = skipWhitespace(text, index)

        local char = text:sub(index, index)
        if char == "}" then
            return result, index + 1
        elseif char ~= "," then
            decodeError(index, "expected ',' or '}'")
        end

        index = skipWhitespace(text, index + 1)
    end
end

function parseValue(text, index)
    index = skipWhitespace(text, index)
    local char = text:sub(index, index)

    if char == '"' then
        return parseString(text, index)
    elseif char == "{" then
        return parseObject(text, index)
    elseif char == "[" then
        return parseArray(text, index)
    elseif char == "t" then
        return parseLiteral(text, index, "true", true)
    elseif char == "f" then
        return parseLiteral(text, index, "false", false)
    elseif char == "n" then
        return parseLiteral(text, index, "null", nil)
    else
        return parseNumber(text, index)
    end
end

function Json.decode(text)
    local value, index = parseValue(text, 1)
    index = skipWhitespace(text, index)
    if index <= #text then
        decodeError(index, "unexpected trailing content")
    end
    return value
end

return Json
