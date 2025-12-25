local Config = {
    addToAppStore = false
}

local appOpen = false

local function ForceNui(isOpen)
    if isOpen then
        SetNuiFocus(true, true)            -- Maus + Tastatur im NUI
        SetNuiFocusKeepInput(false)        -- NICHT ans Game durchreichen
    else
        SetNuiFocus(false, false)
        SetNuiFocusKeepInput(false)
    end
end

-- Hard input jail: blockt wirklich alles im Game, außer ESC (322)
CreateThread(function()
    while true do
        if appOpen then
            -- falls irgendwas dein KeepInput wieder auf true setzt -> jede frame zurückprügeln
            SetNuiFocus(true, true)
            SetNuiFocusKeepInput(false)

            -- block ALLES im Game (0 = INPUTGROUP_MOVE)
            DisableAllControlActions(0)

            -- nur ESC wieder erlauben (damit du notfalls raus kommst)
            EnableControlAction(0, 322, true) -- ESC

            Wait(0)
        else
            Wait(250)
        end
    end
end)

RegisterNetEvent('codem-phone:phoneLoaded')
AddEventHandler('codem-phone:phoneLoaded', function()
    Wait(2000)
    LoadPhoneApp()
end)

AddEventHandler('onResourceStart', function(resourceName)
    if (resourceName == GetCurrentResourceName()) then
        Wait(2000)
        LoadPhoneApp()
    end
end)

function LoadPhoneApp()
    while GetResourceState('codem-phone') ~= 'started' do
        print('^3[moritz-codem-frakwerbung] Waiting for codem-phone...^7')
        Wait(150)
    end

    Wait(800)

    local htmlContent = LoadResourceFile(GetCurrentResourceName(), 'ui/index.html')
    if not htmlContent then
        print('^1[moritz-codem-frakwerbung] Failed to load ui/index.html^7')
        return
    end

    local success, err = exports['codem-phone']:AddCustomApp({
        identifier = 'moritz-codem-frakwerbung',
        name = 'Fraktionswerbung',
        icon = 'nui://moritz-codem-frakwerbung/ui/icon.svg',
        ui = htmlContent,
        description = 'Oeffentliche Fraktionsankuendigungen',
        defaultApp = true,
        notification = true,

        addAppStore = Config.addToAppStore,

        onOpen = function()
            appOpen = true
            ForceNui(true)
        end,

        onClose = function()
            appOpen = false
            ForceNui(false)
        end
    })

    if success then
        print('^2[moritz-codem-frakwerbung] App registered^7')
    else
        print('^1[moritz-codem-frakwerbung] Register failed: ' .. tostring(err) .. '^7')
    end
end
