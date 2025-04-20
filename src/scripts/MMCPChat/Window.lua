MMCP = MMCP or {}

function MMCP.cmdLineAction(clientName, text)
    if text == "/exit" then
        MMCP.stopPrivateChat()
        return
    end
    mmcp.chatTo(clientName, text)
end

function MMCP.startPrivateChat(clientName)
    -- Open a command line in this console that will private chat this client
    MMCP.console:enableCommandLine()
    -- hook the console commandline so we can send commands to that profile
    MMCP.console:setCmdAction(MMCP.cmdLineAction, clientName)

    -- Set the title of the container to "Chatting to <name>"
    MMCP.window:setTitle(string.format("MMCP - Chatting to %s, type /exit to stop", clientName))
end

function MMCP.stopPrivateChat()
    MMCP.console:disableCommandLine()
    MMCP.window:setTitle("MMCP Connections")
end

MMCP.window = MMCP.window or Adjustable.Container:new({
    name = "MMCP Connections"
})

MMCP.console = Geyser.MiniConsole:new({
    name = "MMCPConsole",
    width = "100%", height = "100%",
    x = 0, y = 0,
    autoWrap = false,
    color = "black",
    scrollBar = false,
    fontSize = 13,
}, MMCP.window)

function MMCP.UpdateConsole()
    MMCP.console:clear()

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

    local headerFormat = string.format("<white>%%-4s %%-%ds  %%-%ds  %%-5s\n", nameLen, hostLen)
    local nameFormat = string.format("%%-%ds  ", nameLen)
    local lastFormat = string.format("%%-%ds  %%-5d\n", hostLen)

    MMCP.console:cecho(string.format("<b>"..headerFormat, "Id", "Name", "Host", "Port"))

    for id, client in pairs(clientList) do
        MMCP.console:cecho(string.format("%-4s ", client.id))

        local formattedName = string.format(nameFormat, client.name)

        MMCP.console:cechoPopup(formattedName,  -- text
            {
                function() mmcp.ping(client.id) end,
                function() MMCP.startPrivateChat(client.name) end,
                function() end,
                function() mmcp.unChat(client.id) end

            },  -- commands

            {"Ping", "Private Chat", "==========", "Disconnect"},   -- hints
            true    -- useCurrentFormatElseDefault
        )

        MMCP.console:cecho(string.format(lastFormat, client.host, client.port))

    end
end

registerNamedEventHandler("MMCPChat", "WindowUpdate", "sysMMCPPeerUpdateEvent", [[MMCP.UpdateConsole()]])