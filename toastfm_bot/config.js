module.exports = {
    token: process.env.TOKEN || '',
    guildId: process.env.GUILD_ID || '1517046711330279424',
    apiUrl: process.env.API_URL || 'http://localhost:30120',
    apiKey: process.env.API_KEY || '',

    // Channel names to find (matched by name, no emoji needed)
    channels: {
        chat: 'general-chat',
        announcements: 'announcements',
        chatLog: 'chat-log',
        connectLog: 'player-connect-log',
        moneyLog: 'money-log',
        adminLog: 'admin-action-log',
        adminChat: 'staff-chat',
    },

    // Role mapping: FiveM admin group -> Discord role name
    roleMapping: {
        superadmin: 'Admin',
        admin: 'Admin',
        mod: 'Staff',
    },

    // Auto-role assigned to new members on join
    autoRole: 'Northpoint',

    pollInterval: 2000,
    webhookUrl: '',
}
