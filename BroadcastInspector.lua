local BroadcastInspector = {}

local addonName = "BroadcastInspector"
local playerName = GetUnitName("player")

local broadcastData = {}

local bandwidthBits = 32*8
local libHeaderBitSize = 2*8
local msgMaxSize = bandwidthBits - headerBitSize

local EM = GetEventManager() 

local PlayerInspector 

--[[ --------------------- ]]
--[[ -- Inspector Class -- ]]
--[[ --------------------- ]]

local Inspector = {}

function Inspector:New( unitName ) 
    Obj = setmetatable({}, self) 
    self.__index = self

    Obj.unit = unitName
    --Obj.msgData = {}
    return Obj
end

function Inspector:ResetMsg() 
    self.msgData = { time = GetGameTimeMilliseconds() } 
end

function Inspector:AddMsgData(handlerName, protocolName, msgBits, hasContinuation) 
    table.insert(self.msgData, {handler = handlerName, protocol = protocolName, bits = msgBits} )
    self.msgData.hasContinuation = self.msgData.hasContinuation or hasContinuation  
end

function Inspector:AnalyseMsg() 
    local hasContinuation
    local msgSize = 0 
    for _, data in ipairs( self.msgData ) do 
        msgSize = msgSize + data.bits
        hasContinuation = hasContinuation or data.hasContinuation
    end

    local suf = hasContinuation and "queue" or "complete"
    local str = zo_strformat("[<<1>>] PlayerBroadcast <<2>>/<<3>> ()", self.msgData["timestamp"], msgSize, msgMaxSize, suf ) 
end


--[[ ---------------- ]]
--[[ -- Addon Core -- ]]
--[[ ---------------- ]]

--- Concept / Brainstorming 
-- Receiving an event closes the previous time stamp 
-- save everything to the unitname
-- save for each id the total bit size 
-- make a lookup table for id names 
-- check for a way to figure out handler name
-- for proof of concept, have a "start recording" and "end recording" 
-- for proof of concept, only track the player data


local function OnBroadcastReceived(_, unitTag)     
    local senderName = GetUnitName(unitTag)
    if senderName ~= playerName then return end -- tracking only the player for now

    --- Finish Previous Broadcast 
    if PlayerInspector:HasMsgData() then PlayerInspector:AnalyseMsg() end

    --- Start Recording New Broadcast 
    PlayerInspector:ResetMsg()    

end

--- @Todo, think of a better naming 
local function OnMsgAnalysisDataReceived(unitTag, handlerName, protocolName, msgBits, hasContinuation ) 
    local senderName = GetUnitName(unitTag) 
    if senderName ~= playerName then return end -- tracking only the player for now
    -- Get the correct inspector 
    -- add the data  
    PlayerInspector:AddMsgData(handlerName, protocolName, msgBits, hasContinuation) 

end


local function Initialize() 
    PlayerInspector = Inspector:New( GetUnitName("player") ) 
    
    LibGroupBroadcast:RegisterForMsgAnalysisData( OnMsgAnalysisDataReceived ) ---@ToDo Need to implement this via a callback manager
    
    EM:RegisterForEvent(addonName, EVENT_GROUP_ADD_ON_DATA_RECEIVED, OnBroadcastReceived)  
end


local function OnAddonLoaded(_, loadedAddonName)
    if loadedAddonName == addonName then 
        EM:UnregisterForEvent(addonName, EVENT_ADD_ON_LOADED) 
        Initialize() 
    end 
end


EM:RegisterForEvent( addonName, EVENT_ADD_ON_LOADED, OnAddonLoaded) 