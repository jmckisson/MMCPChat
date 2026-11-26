MMChat = MMChat or {}

function MMChat.cmdLineAction(clientName, text)
    if text == "/exit" then
        MMChat.stopPrivateChat()
        return
    end
    mmcp.chatTo(clientName, text)
end

-- The container the console currently lives in: a section of the MedUI dock
-- while MedUI's docked layout is on, otherwise our own window.
function MMChat.home()
    local docked = MedUI and MedUI.Layout and MedUI.Layout.externalHome
        and MedUI.Layout.externalHome("mmchat")
    return docked or MMChat.window
end

function MMChat.startPrivateChat(clientName)
    -- Open a command line in this console that will private chat this client
    MMChat.console:enableCommandLine()
    -- hook the console commandline so we can send commands to that profile
    MMChat.console:setCmdAction(MMChat.cmdLineAction, clientName)

    -- Set the title of the container to "Chatting to <name>"
    MMChat.home():setTitle(string.format("MMCP - Chatting to %s, type /exit to stop", clientName))
end

function MMChat.stopPrivateChat()
    MMChat.console:disableCommandLine()
    MMChat.home():setTitle("MMCP Connections")
end

MMChat.window = MMChat.window or Adjustable.Container:new({
    name = "MMCP Connections"
})

MMChat.console = MMChat.console or Geyser.MiniConsole:new({
    name = "MMCPConsole",
    width = "100%", height = "100%",
    x = 0, y = 0,
    autoWrap = false,
    color = "black",
    scrollBar = false,
    fontSize = 13,
}, MMChat.window)


-- Helper functions for the contextual menu, we want to UpdateConsole after these calls
-- so the menu is updated to reflect the state
function MMChat.SetIgnore(clientId)
    mmcp.ignore(clientId)
    MMChat.UpdateConsole()
end


function MMChat.SetPrivate(clientId)
    mmcp.setPrivate(clientId)
    MMChat.UpdateConsole()
end


function MMChat.SetAllowSnoop(clientId)
    mmcp.allowSnoop(clientId)
    MMChat.UpdateConsole()
end


function MMChat.UpdateConsole()
    MMChat.console:clear()

    local clientList = mmcp.getClientList()

    if not clientList then
        return
    end

    -- Find longest client name and host
    local nameLen = 12
    local hostLen = 12
    for id, client in pairs(clientList) do
        if string.len(client.name) > nameLen then
            nameLen = string.len(client.name)
        end
        if string.len(client.host) > hostLen then
            hostLen = string.len(client.host)
        end
    end

    local headerFormat = string.format("<white>%%-4s %%-%ds  %%-%ds  %%-5s  %%-8s\n", nameLen, hostLen)
    local nameFormat = string.format("%%-%ds  ", nameLen)
    local lastFormat = string.format("%%-%ds  %%-5d  %%-8s\n", hostLen)

    MMChat.console:cecho(string.format("<b>"..headerFormat, "Id", "Name", "Host", "Port", "Flags"))

    for id, client in pairs(clientList) do

        local clientFlags = mmcp.getClientFlags(client.id)

        MMChat.console:cecho(string.format("%-4s ", client.id))

        local formattedName = string.format(nameFormat, client.name)

        local hints = {
            "Private Chat",
            "----------",
            "Ping",
            clientFlags:find("I") and "Un-Ignore" or "Ignore",
            clientFlags:find("P") and "Set Public" or "Set Private",
            "----------",
            clientFlags:find("n") and "Disallow Snoop" or "Allow Snoop",
            "Snoop",
            "----------",
            "Disconnect"
        }

        MMChat.console:cechoPopup(formattedName,  -- text
            {
                function() MMChat.startPrivateChat(client.name) end,
                function() end,
                function() mmcp.ping(client.id) end,
                function() MMChat.SetIgnore(client.id) end,
                function() MMChat.SetPrivate(client.id) end,
                -- function() mmcp.serve(client.id) end,
                function() end,
                function() MMChat.SetAllowSnoop(client.id) end,
                function() mmcp.snoop(client.id) end,
                function() end,
                function() mmcp.disconnect(client.id) end,

            },  -- commands
            hints,
            true    -- useCurrentFormatElseDefault
        )

        MMChat.console:cecho(string.format(lastFormat, client.host, client.port, clientFlags))

    end
end

registerNamedEventHandler("MMChat", "WindowUpdate", "sysMMCPPeerUpdateEvent", MMChat.UpdateConsole)


-- ── MedUI / Muxlet integration ──────────────────────────────────────────────
-- MedUI is an optional, soft dependency: guard every call, and re-register
-- whenever MedUI (re)loads and announces the API (both are idempotent).

-- Contribute the MMCP console as a Muxlet pane content type via MedUI's bridge.
function MMChat.registerWithMedUI()
    if not (MedUI and MedUI.Mux and MedUI.Mux.registerExternal) then return end
    MedUI.Mux.registerExternal({
        key         = "mmchat",
        contentId   = "mmchat_console",
        name        = "MMCP Chat",
        description = "MMCP peer connections / chat console",
        package     = "MMChat",
        ready       = function() return (MMChat and MMChat.window and MMChat.console) and true or false end,
        widgets     = function() return {MMChat.console} end,
        -- MedUI's bridge sends the console to its dock section instead while
        -- the docked layout is on (same key as the dock registration below)
        home        = function() return MMChat.window end,
    })
end

-- Put the MMCP console in MedUI's dock (Mudlet 5.0+, when MedUI's docked
-- layout is on); with the classic layout it stays in MMChat.window.
function MMChat.registerWithMedUIDock()
    if not (MedUI and MedUI.Layout and MedUI.Layout.registerExternal) then return end
    if not (MMChat.window and MMChat.console) then return end
    MedUI.Layout.registerExternal({
        key     = "mmchat",
        title   = "MMCP Connections",
        package = "MMChat",
        widgets = function() return {MMChat.console} end,
        home    = function() return MMChat.window end,
    })
end

registerNamedEventHandler("MMChat", "MMChatMedUIReady", "MedUIMuxReady", MMChat.registerWithMedUI)
registerNamedEventHandler("MMChat", "MMChatMedUIDockReady", "MedUIDockReady", MMChat.registerWithMedUIDock)
MMChat.registerWithMedUI()
MMChat.registerWithMedUIDock()