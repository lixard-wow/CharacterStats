local addonName, CS = ...
local Builder = {}
CS.ConfigBuilder = Builder
local LABEL_WIDTH = 210
local CONTROL_WIDTH = 240
local COLUMN_GAP = 14
local ROW_GAP = 6
local SECTION_GAP = 12
local MIN_ROW_HEIGHT = 24
local BUTTON_HEIGHT = 24
local BUTTON_GAP = 6
local function GetDB()
    return CS.db or CS.DEFAULTS
end
local function ReadValue(entry, db)
    if entry.get then
        return entry.get(db)
    end
    local value = db[entry.key]
    if value == nil then
        value = CS.DEFAULTS[entry.key]
    end
    return value
end
local function WriteValue(entry, value)
    local db = CS.db
    if not db then return end
    if entry.set then
        entry.set(db, value)
    else
        db[entry.key] = value
    end
end
local function ResolveItems(entry)
    if type(entry.items) == "function" then
        return entry.items()
    end
    return entry.items or {}
end
local function TextForValue(items, value)
    for _, item in ipairs(items) do
        if item.value == value then
            return item.text
        end
    end
    return value ~= nil and tostring(value) or ""
end
local function Resolve(value, db)
    if type(value) == "function" then
        return value(db)
    end
    return value
end
local function CreateText(row, text, colorKey)
    local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    fs:SetText(text or "")
    CS.ConfigWidgets.ApplyFontColor(fs, colorKey)
    return fs
end
local function CreateRowLabel(row, text)
    local label = CreateText(row, text, "textMuted")
    label:SetPoint("LEFT", row, "LEFT", 0, 0)
    label:SetWidth(LABEL_WIDTH)
    return label
end
local BUILDERS = {}
function BUILDERS.header(_, entry, row)
    local control = {}
    control.line = row:CreateTexture(nil, "ARTWORK")
    control.line:SetPoint("TOPLEFT")
    control.line:SetPoint("TOPRIGHT")
    control.line:SetHeight(1)
    CS.ConfigWidgets.ApplyTextureColor(control.line, "border", 1)
    control.text = CreateText(row, entry.label, "heading")
    control.text.themeRole = "heading"
    control.text:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 2)
    function control:Place(first)
        self.line:SetShown(not first)
        return first and 20 or 20 + SECTION_GAP
    end
    return control
end
function BUILDERS.note(_, entry, row)
    local control = {}
    control.text = CreateText(row, "", "textMuted")
    control.text:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -2)
    function control:Refresh(db)
        self.text:SetText(Resolve(entry.text, db) or "")
    end
    function control:Place(_, width)
        self.text:SetWidth(width)
        return math.ceil(self.text:GetStringHeight() or 12) + 6
    end
    return control
end
function BUILDERS.toggle(page, entry, row)
    local control = { label = CreateRowLabel(row, entry.label) }
    local toggle = CS.ConfigWidgets.CreateToggle(row, "")
    toggle:SetPoint("LEFT", row, "LEFT", LABEL_WIDTH + COLUMN_GAP, 0)
    toggle:SetHitRectInsets(-(LABEL_WIDTH + COLUMN_GAP), 0, -3, -3)
    toggle:SetOnClick(function(self)
        WriteValue(entry, self:GetChecked())
        page:OnValueChanged(entry, self:GetChecked())
    end)
    function control:Refresh(db)
        toggle:SetChecked(ReadValue(entry, db) == true)
    end
    return control
end
function BUILDERS.slider(page, entry, row)
    local control = { label = CreateRowLabel(row, entry.label) }
    local slider = CS.ConfigWidgets.CreateSlider(row, {
        min = entry.min,
        max = entry.max,
        step = entry.step,
        format = entry.format,
        formatValue = entry.formatValue,
        value = entry.min,
        commitOnRelease = entry.commitOnRelease,
        onChange = function(value)
            WriteValue(entry, value)
            page:OnValueChanged(entry, value)
        end,
    })
    slider:ClearAllPoints()
    slider:SetPoint("LEFT", row, "LEFT", LABEL_WIDTH + COLUMN_GAP, 0)
    slider:SetSize(CONTROL_WIDTH - 60, 12)
    slider.track:ClearAllPoints()
    slider.track:SetPoint("LEFT", slider, "LEFT", 0, 0)
    slider.track:SetPoint("RIGHT", slider, "RIGHT", 0, 0)
    slider.valueText:ClearAllPoints()
    slider.valueText:SetPoint("LEFT", slider.track, "RIGHT", 10, 0)
    slider.valueText:SetWidth(50)
    slider.valueText:SetJustifyH("LEFT")
    function control:Refresh(db)
        slider:SetValue(ReadValue(entry, db), false)
    end
    return control
end
function BUILDERS.dropdown(page, entry, row)
    local control = { label = CreateRowLabel(row, entry.label) }
    local _, dropdown = CS.ConfigWidgets.CreateDropdown(row, "", CONTROL_WIDTH, { fixedWidth = true })
    dropdown:SetPoint("LEFT", row, "LEFT", LABEL_WIDTH + COLUMN_GAP, 0)
    dropdown:SetOnChange(function(value)
        WriteValue(entry, value)
        page:OnValueChanged(entry, value)
    end)
    local items
    function control:Refresh(db)
        if not items or entry.dynamicItems then
            items = ResolveItems(entry)
            dropdown:SetItems(items)
        end
        local value = ReadValue(entry, db)
        dropdown:SetValue(value, TextForValue(items, value))
    end
    return control
end
function BUILDERS.color(page, entry, row)
    local Widgets = CS.ConfigWidgets
    local control = { label = CreateRowLabel(row, entry.label) }
    local swatch = Widgets.CreateSwatch(row)
    swatch:SetPoint("LEFT", row, "LEFT", LABEL_WIDTH + COLUMN_GAP, 0)
    local function Store(r, g, b)
        WriteValue(entry, { r = r, g = g, b = b })
        page:OnValueChanged(entry)
    end
    swatch:SetScript("OnClick", function()
        local c = ReadValue(entry, GetDB()) or { r = 1, g = 1, b = 1 }
        Widgets.OpenColorPicker(c.r or 1, c.g or 1, c.b or 1, Store, Store)
    end)
    function control:Refresh(db)
        local c = ReadValue(entry, db) or { r = 1, g = 1, b = 1 }
        swatch:SetColor(c.r, c.g, c.b, 1)
    end
    return control
end
function BUILDERS.anchor(page, entry, row)
    local control = { label = CreateRowLabel(row, entry.label) }
    local picker = CS.ConfigWidgets.CreateAnchorPicker(row, function(value)
        WriteValue(entry, value)
        page:OnValueChanged(entry, value)
    end)
    picker:SetPoint("LEFT", row, "LEFT", LABEL_WIDTH + COLUMN_GAP, 0)
    function control:Refresh(db)
        picker:SetValue(ReadValue(entry, db))
    end
    control.minHeight = picker:GetHeight() + 4
    return control
end
function BUILDERS.buttons(page, entry, row)
    local Widgets = CS.ConfigWidgets
    local control = { buttons = {} }
    for _, def in ipairs(entry.buttons) do
        local button = Widgets.CreateFlatButton(row, 80, BUTTON_HEIGHT, def.label)
        if def.danger then
            Widgets.StyleDanger(button)
        end
        button:SetScript("OnClick", function()
            def.onClick(page)
        end)
        control.buttons[#control.buttons + 1] = { frame = button, def = def }
    end
    function control:Place(_, width)
        local db = GetDB()
        local x, y = 0, 0
        for _, button in ipairs(self.buttons) do
            local shown = not (button.def.hidden and button.def.hidden(db))
            button.frame:SetShown(shown)
            if shown then
                local buttonWidth = math.ceil(button.frame.text:GetStringWidth() or 60) + 24
                if x > 0 and x + buttonWidth > width then
                    x = 0
                    y = y + BUTTON_HEIGHT + BUTTON_GAP
                end
                button.frame:SetWidth(buttonWidth)
                button.frame:ClearAllPoints()
                button.frame:SetPoint("TOPLEFT", row, "TOPLEFT", x, -y)
                x = x + buttonWidth + BUTTON_GAP
            end
        end
        return y + BUTTON_HEIGHT
    end
    return control
end
function BUILDERS.custom(page, entry, row)
    return entry.create(row, page)
end
local function RowHeight(control, first, width)
    if control.Place then
        return control:Place(first, width)
    end
    local height = control.minHeight or MIN_ROW_HEIGHT
    if control.label then
        height = math.max(height, math.ceil(control.label:GetStringHeight() or 0) + 6)
    end
    return height
end
function Builder.Build(parent, entries, opts)
    opts = opts or {}
    local page = { controls = {} }
    for _, entry in ipairs(entries) do
        if (not entry.retailOnly or CS.IS_RETAIL) and (not entry.available or entry.available()) then
            local row = CreateFrame("Frame", nil, parent)
            row:SetHeight(MIN_ROW_HEIGHT)
            local control = BUILDERS[entry.kind](page, entry, row)
            control.entry = entry
            control.row = row
            page.controls[#page.controls + 1] = control
        end
    end
    function page:Layout()
        local width = parent:GetWidth() or 0
        if width < 2 then return end
        self.width = width
        local y, first = 0, true
        for _, control in ipairs(self.controls) do
            if control.visible then
                local height = RowHeight(control, first, width)
                control.row:ClearAllPoints()
                control.row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y)
                control.row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, -y)
                control.row:SetHeight(height)
                y = y + height + ROW_GAP
                first = false
            end
        end
        parent:SetHeight(math.max(1, y))
    end
    function page:Refresh()
        local db = GetDB()
        for _, control in ipairs(self.controls) do
            local entry = control.entry
            control.visible = not (entry.hidden and entry.hidden(db))
            control.row:SetShown(control.visible)
            if control.visible and control.Refresh then
                control:Refresh(db)
            end
        end
        self:Layout()
    end
    function page:OnValueChanged(entry, value)
        local handler = entry.onChange or opts.onChange
        if handler then
            handler(value)
        end
        self:Refresh()
    end
    parent:HookScript("OnSizeChanged", function(_, width)
        if page.width and math.abs((width or 0) - page.width) > 0.5 then
            page:Layout()
        end
    end)
    return page
end
return Builder
