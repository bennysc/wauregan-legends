local Input = {}

Input.hoveredButton = nil
Input.mouseX = 0
Input.mouseY = 0
Input.buttons = {}

function Input.beginFrame()
    Input.buttons = {}
    Input.hoveredButton = nil
end

function Input.registerButton(id, x, y, w, h, callback)
    Input.buttons[#Input.buttons + 1] = {
        id = id,
        x = x, y = y, w = w, h = h,
        callback = callback,
    }
end

function Input.updateHover(mx, my)
    Input.mouseX = mx or Input.mouseX
    Input.mouseY = my or Input.mouseY
    Input.hoveredButton = nil
    for _, btn in ipairs(Input.buttons) do
        if Input.mouseX >= btn.x and Input.mouseX <= btn.x + btn.w
            and Input.mouseY >= btn.y and Input.mouseY <= btn.y + btn.h then
            Input.hoveredButton = btn.id
            return
        end
    end
end

function Input.handleClick(x, y)
    for i = #Input.buttons, 1, -1 do
        local btn = Input.buttons[i]
        if x >= btn.x and x <= btn.x + btn.w
            and y >= btn.y and y <= btn.y + btn.h then
            if btn.callback then
                btn.callback()
            end
            return true
        end
    end
    return false
end

function Input.isHovered(id)
    return Input.hoveredButton == id
end

return Input
