XRB = XRB or {}

local isServer = IsDuplicityVersion()
local cachedFrameworkName
local cachedCore = {}

local function resourceStarted(resourceName)
    return GetResourceState(resourceName) == 'started'
end

local function normalizeFrameworkName(name)
    if type(name) ~= 'string' or name == '' then
        return 'auto'
    end

    name = string.lower(name)

    if name == 'qbx_core' then
        return 'qbx'
    end

    if name == 'qb-core' then
        return 'qb'
    end

    if name == 'es_extended' then
        return 'esx'
    end

    return name
end

function XRB.ResourceStarted(resourceName)
    return resourceStarted(resourceName)
end

function XRB.DetectFramework(preferred)
    local normalized = normalizeFrameworkName(preferred)

    if normalized ~= 'auto' and normalized ~= 'standalone' then
        return normalized
    end

    if cachedFrameworkName then
        return cachedFrameworkName
    end

    if resourceStarted('qbx_core') then
        cachedFrameworkName = 'qbx'
    elseif resourceStarted('qb-core') then
        cachedFrameworkName = 'qb'
    elseif resourceStarted('es_extended') then
        cachedFrameworkName = 'esx'
    else
        cachedFrameworkName = 'standalone'
    end

    return cachedFrameworkName
end

function XRB.GetCoreObject(preferred)
    local framework = XRB.DetectFramework(preferred)
    local ok, core

    if cachedCore[framework] then
        return cachedCore[framework], framework
    end

    if framework == 'qb' and resourceStarted('qb-core') then
        ok, core = pcall(function()
            return exports['qb-core']:GetCoreObject()
        end)
        cachedCore[framework] = ok and core or false
    elseif framework == 'qbx' and resourceStarted('qbx_core') then
        ok, core = pcall(function()
            return exports.qbx_core:GetCoreObject()
        end)
        cachedCore[framework] = ok and core or false
    elseif framework == 'esx' and resourceStarted('es_extended') then
        ok, core = pcall(function()
            return exports.es_extended:getSharedObject()
        end)
        cachedCore[framework] = ok and core or false
    else
        cachedCore[framework] = false
    end

    return cachedCore[framework] or nil, framework
end

function XRB.HasValue(list, value)
    if type(list) ~= 'table' then
        return false
    end

    for i = 1, #list do
        if list[i] == value then
            return true
        end
    end

    return false
end

function XRB.Notify(target, payload)
    local data = payload

    if type(data) ~= 'table' then
        data = {
            description = tostring(payload or ''),
        }
    end

    data.title = data.title or 'XRB'
    data.type = data.type or 'inform'
    data.duration = data.duration or 5000

    if isServer then
        if type(target) ~= 'number' then
            return false, 'invalid_target'
        end

        if resourceStarted('ox_lib') then
            TriggerClientEvent('ox_lib:notify', target, data)
            return true
        end

        local core, framework = XRB.GetCoreObject()

        if framework == 'qb' and core and core.Functions and core.Functions.Notify then
            TriggerClientEvent('QBCore:Notify', target, data.description or data.title, data.type, data.duration)
            return true
        end

        if framework == 'esx' and core then
            TriggerClientEvent('esx:showNotification', target, data.description or data.title)
            return true
        end

        return false, 'no_notify_backend'
    end

    local ox = rawget(_G, 'lib')
    if ox and ox.notify then
        ox.notify(data)
        return true
    end

    local core, framework = XRB.GetCoreObject()

    if framework == 'qb' and core and core.Functions and core.Functions.Notify then
        core.Functions.Notify(data.description or data.title, data.type, data.duration)
        return true
    end

    if framework == 'esx' and core and core.ShowNotification then
        core.ShowNotification(data.description or data.title)
        return true
    end

    return false, 'no_notify_backend'
end

exports('DetectFramework', XRB.DetectFramework)
exports('GetCoreObject', XRB.GetCoreObject)
exports('Notify', XRB.Notify)
