local insideHook = {}
local tooltipMoney = {}
local tooltipLinks = {}

local original_SetTooltipMoney = SetTooltipMoney
function SetTooltipMoney(frame, money)
    if insideHook[frame] then
        tooltipMoney[frame] = tonumber(money) or 0
    else
        original_SetTooltipMoney(frame, money)
    end
end

local function GetItemString(link)
    if link then
        local _, _, id = string.find(link, "item:(%d+:%d+:%d+)")
        return id
    end
    return nil
end

function Rack.GetSetsString(itemString)
    local str = ""
    local n = 0
    for name, set in pairs(Rack_User[Rack.user].Sets) do
        if type(set) == "table" then
            for slot, item in pairs(set) do
                if type(item) == "table" and item.id == itemString then
                    str = str..name..", "
                    n = n + 1
                    break
                end
            end
        end
    end
    str = string.gsub(str, ", $", "", 1)
    return str, n
end

local TooltipMethods = {
    SetBagItem = function(self, container, slot)
        tooltipLinks[self] = GetContainerItemLink(container, slot)
    end,
    SetInventoryItem = function(self, unit, slot, nameOnly)
        tooltipLinks[self] = GetInventoryItemLink(unit, slot)
    end,
    SetLootRollItem = function(self, rollID)
        tooltipLinks[self] = GetLootRollItemLink(rollID)
    end,
    SetLootItem = function(self, slot)
        tooltipLinks[self] = GetLootSlotLink(slot)
    end,
    SetMerchantItem = function(self, merchantIndex)
        tooltipLinks[self] = GetMerchantItemLink(merchantIndex)
    end,
    SetQuestLogItem = function(self, itemType, index)
        tooltipLinks[self] = GetQuestLogItemLink(itemType, index)
    end,
    SetQuestItem = function(self, itemType, index)
        tooltipLinks[self] = GetQuestItemLink(itemType, index)
    end,
    SetHyperlink = function(self, arg1)
        tooltipLinks[self] = arg1
    end,
    SetInboxItem = function(self, mailID, attachmentIndex)
        if GetInboxItemLink then
            tooltipLinks[self] = GetInboxItemLink(mailID, attachmentIndex)
        end
    end,
    SetCraftItem = function(self, skill, slot)
        tooltipLinks[self] = GetCraftReagentItemLink(skill, slot)
    end,
    SetCraftSpell = function(self, slot)
        tooltipLinks[self] = GetCraftItemLink(slot)
    end,
    SetTradeSkillItem = function(self, skillIndex, reagentIndex)
        if reagentIndex then
            tooltipLinks[self] = GetTradeSkillReagentItemLink(skillIndex, reagentIndex)
        else
            tooltipLinks[self] = GetTradeSkillItemLink(skillIndex)
        end
    end,
    SetAuctionItem = function(self, atype, index)
        tooltipLinks[self] = GetAuctionItemLink(atype, index)
    end,
    SetTradePlayerItem = function(self, index)
        tooltipLinks[self] = GetTradePlayerItemLink(index)
    end,
    SetTradeTargetItem = function(self, index)
        tooltipLinks[self] = GetTradeTargetItemLink(index)
    end,
}

function Rack.AddSetsLine(tooltip)
    if ItemRack_Settings.TooltipAddSetsLine == "ON" then
        local itemString = GetItemString(tooltipLinks[tooltip])
        if itemString then
            local sets, n = Rack.GetSetsString(itemString)
            if n > 0 then
                local text = string.format(ItemRackText.EQUIPMENT_SETS, sets)
                tooltip:AddLine(text, nil, nil, nil, n > 3)
                tooltip:Show()
            end
        end
    end
    local money = tonumber(tooltipMoney[tooltip]) or 0
    if money > 0 then
        original_SetTooltipMoney(tooltip, money)
        tooltip:Show()
    end
end

function Rack.HookTooltip(tooltip)
    if not (tooltip and type(tooltip.GetFrameType) == "function" and tooltip:GetFrameType() == "GameTooltip") then
        return
    end

    for method, hook in pairs(TooltipMethods) do
        local original = tooltip[method]
        local method, hook = method, hook
        tooltip[method] = function(self, a1, a2, a3)
            insideHook[self] = true
            local r1, r2, r3 = original(self, a1, a2, a3)
            insideHook[self] = nil
            hook(self, a1, a2, a3)
            Rack.AddSetsLine(self)
            return r1, r2, r3
        end
    end

    local original_OnHide = tooltip:GetScript("OnHide")
    tooltip:SetScript("OnHide", function()
        if original_OnHide then original_OnHide(tooltip) end
        tooltipLinks[tooltip] = nil
        tooltipMoney[tooltip] = 0
    end)
end

Rack.HookTooltip(GameTooltip)
Rack.HookTooltip(ItemRefTooltip)
