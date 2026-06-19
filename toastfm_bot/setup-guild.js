const { Client, GatewayIntentBits, ChannelType, PermissionsBitField } = require('discord.js');
const config = require('./config');

const client = new Client({ intents: [GatewayIntentBits.Guilds] });

// Layout: { categoryName: [{ channelName, type, permissions }] }
const layout = {
    '📢 INFORMATION': [
        { name: 'welcome', text: 'Server introduction\nConnect link\nImportant information', lock: false },
        { name: 'rules', text: 'Discord Rules\nServer Rules', lock: true },
        { name: 'announcements', text: 'Server updates\nPatch notes\nEvent announcements', lock: true },
        { name: 'faq', text: 'Common questions\nCommands', lock: false },
        { name: 'server-status', text: 'Bot posts:\nServer Online/Offline\nPlayer Count\nQueue Status\nRestart Timers', lock: true },
    ],
    '🌎 COMMUNITY': [
        { name: 'general-chat', text: 'General discussion', lock: false },
        { name: 'media', text: 'Screenshots\nClips\nMemes', lock: false },
        { name: 'suggestions', text: 'Community suggestions', lock: false },
        { name: 'polls', text: 'Staff-created polls', lock: false },
        { name: 'looking-for-rp', text: 'Find groups\nFind businesses\nFind gangs', lock: false },
        { name: 'event-promotions', text: 'Business events\nHouse parties\nCommunity events', lock: false },
        { name: 'General', type: ChannelType.GuildVoice, lock: false },
        { name: 'RP Discussion', type: ChannelType.GuildVoice, lock: false },
        { name: 'Event VC', type: ChannelType.GuildVoice, lock: false },
    ],
    '🚓 WHITELISTED DEPARTMENTS': [
        { name: 'lspd-chat', lock: true },
        { name: 'bcso-chat', lock: true },
        { name: 'safd-chat', lock: true },
        { name: 'doj-chat', lock: true },
        { name: 'LSPD VC', type: ChannelType.GuildVoice, lock: true },
        { name: 'BCSO VC', type: ChannelType.GuildVoice, lock: true },
        { name: 'SAFD VC', type: ChannelType.GuildVoice, lock: true },
        { name: 'DOJ VC', type: ChannelType.GuildVoice, lock: true },
    ],
    '💰 CRIMINAL ORGANIZATIONS': [
        { name: 'gang-recruitment', lock: false },
        { name: 'gang-announcements', lock: false },
    ],
    '🎫 SUPPORT': [
        { name: 'create-ticket', lock: false },
        { name: 'player-reports', lock: true },
        { name: 'staff-applications', lock: false },
        { name: 'bug-reports', lock: false },
    ],
    '🎉 EVENTS': [
        { name: 'event-announcements', lock: true },
        { name: 'event-signups', lock: false },
        { name: 'event-results', lock: false },
        { name: 'Event Waiting Room', type: ChannelType.GuildVoice, lock: false },
        { name: 'Event Arena', type: ChannelType.GuildVoice, lock: false },
    ],
    '🤖 SERVER BOT': [
        { name: 'bot-commands', text: 'Public commands', lock: false },
        { name: 'economy', text: 'If using economy integration', lock: false },
        { name: 'vehicle-lookup', text: 'VIN checks\nVehicle searches', lock: false },
        { name: 'player-stats', text: 'Player profile commands', lock: false },
    ],
    '🔒 STAFF MANAGEMENT': [
        { name: 'staff-chat', lock: true, staffOnly: true },
        { name: 'management-chat', lock: true, staffOnly: true },
        { name: 'staff-announcements', lock: true, staffOnly: true },
        { name: 'staff-schedule', lock: true, staffOnly: true },
        { name: 'staff-reports', lock: true, staffOnly: true },
        { name: 'Staff VC', type: ChannelType.GuildVoice, lock: true, staffOnly: true },
        { name: 'Management VC', type: ChannelType.GuildVoice, lock: true, staffOnly: true },
    ],
    '📋 FIVEM LOGS': [
        { name: 'server-startup-log', lock: true, staffOnly: true },
        { name: 'server-console', lock: true, staffOnly: true },
        { name: 'player-connect-log', text: 'Joined\nLeft\nQueue', lock: true, staffOnly: true },
        { name: 'death-log', lock: true, staffOnly: true },
        { name: 'kill-log', lock: true, staffOnly: true },
        { name: 'chat-log', text: 'In-game chat', lock: true, staffOnly: true },
        { name: 'command-log', text: 'Commands executed', lock: true, staffOnly: true },
        { name: 'report-log', text: '/report activity', lock: true, staffOnly: true },
        { name: 'admin-action-log', text: 'Kicks\nBans\nRevives\nTeleports', lock: true, staffOnly: true },
        { name: 'money-log', text: 'Cash changes\nBank changes', lock: true, staffOnly: true },
        { name: 'inventory-log', text: 'Item transfers\nDrops\nPickups', lock: true, staffOnly: true },
        { name: 'vehicle-log', text: 'Purchases\nSales\nGarage activity', lock: true, staffOnly: true },
        { name: 'business-log', text: 'Business transactions', lock: true, staffOnly: true },
        { name: 'gang-log', text: 'Gang storage\nGang transactions', lock: true, staffOnly: true },
        { name: 'fraud-log', text: 'Card cloning\nCrypto sticks\nFraud checks', lock: true, staffOnly: true },
        { name: 'heist-log', text: 'Robberies\nVaults\nHeists', lock: true, staffOnly: true },
    ],
    '👑 EXECUTIVE TEAM': [
        { name: 'owner-chat', lock: true, execOnly: true },
        { name: 'financials', lock: true, execOnly: true },
        { name: 'development', lock: true, execOnly: true },
        { name: 'partnerships', lock: true, execOnly: true },
        { name: 'Executive VC', type: ChannelType.GuildVoice, lock: true, execOnly: true },
    ],
    '🔧 DEVELOPMENT': [
        { name: 'dev-chat', lock: true, devOnly: true },
        { name: 'bug-tracker', lock: true, devOnly: true },
        { name: 'script-testing', lock: true, devOnly: true },
        { name: 'script-updates', lock: true, devOnly: true },
        { name: 'Developer VC', type: ChannelType.GuildVoice, lock: true, devOnly: true },
    ],
};

client.once('ready', async () => {
    console.log(`Connected as ${client.user.tag}`);
    const guild = await client.guilds.fetch(config.guildId);
    if (!guild) { console.error('Guild not found'); process.exit(1); }
    console.log(`Setting up: ${guild.name}`);

    // Delete all existing channels
    const existing = await guild.channels.fetch();
    console.log(`Deleting ${existing.size} existing channels...`);
    for (const [, ch] of existing) {
        await ch.delete().catch(() => {});
    }
    console.log('All old channels deleted');

    // Track role names to IDs
    const everyone = guild.roles.everyone;
    const adminRole = guild.roles.cache.find(r => r.name === 'Admin');
    const staffRole = guild.roles.cache.find(r => r.name === 'Staff');
    const execRole = guild.roles.cache.find(r => r.name === 'Executive');
    const devRole = guild.roles.cache.find(r => r.name === 'Developer');

    console.log(`  Roles found: Admin=${!!adminRole} Staff=${!!staffRole} Executive=${!!execRole} Developer=${!!devRole}`);

    let catIndex = 0;
    for (const [catName, channels] of Object.entries(layout)) {
        catIndex++;

        const overwrites = [];
        // Hide entire category from everyone by default
        overwrites.push({
            id: everyone.id,
            deny: [PermissionsBitField.Flags.ViewChannel],
        });

        // Staff category
        const isStaff = catName.includes('🔒') || catName.includes('📋');
        const isExec = catName.includes('👑');
        const isDev = catName.includes('🔧');

        // Grant access to specific roles
        const allowedRoles = [];
        if (catName.includes('📢') || catName.includes('🌎') || catName.includes('🎫') || catName.includes('🎉') || catName.includes('🤖') || catName.includes('💰')) {
            // Public - everyone can see
            overwrites[0] = {
                id: everyone.id,
                allow: [PermissionsBitField.Flags.ViewChannel],
            };
        }
        if (isStaff) {
            if (staffRole) overwrites.push({ id: staffRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
            if (adminRole) overwrites.push({ id: adminRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
        }
        if (isExec) {
            if (execRole) overwrites.push({ id: execRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
        }
        if (isDev) {
            if (devRole) overwrites.push({ id: devRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
        }
        // Executive/Dev also get staff access
        if (isExec || isDev) {
            if (staffRole) overwrites.push({ id: staffRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
            if (adminRole) overwrites.push({ id: adminRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
        }

        const category = await guild.channels.create({
            name: catName,
            type: ChannelType.GuildCategory,
            permissionOverwrites: overwrites,
        });
        console.log(`  [${catIndex}] ${catName}`);

        for (const ch of channels) {
            const chType = ch.type || ChannelType.GuildText;
            const chOverwrites = [];

            // Inherit category permissions, then apply channel-specific overrides
            if (ch.staffOnly) {
                chOverwrites.push({ id: everyone.id, deny: [PermissionsBitField.Flags.ViewChannel] });
                if (staffRole) chOverwrites.push({ id: staffRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
                if (adminRole) chOverwrites.push({ id: adminRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
            }
            if (ch.execOnly) {
                chOverwrites.push({ id: everyone.id, deny: [PermissionsBitField.Flags.ViewChannel] });
                if (execRole) chOverwrites.push({ id: execRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
                if (adminRole) chOverwrites.push({ id: adminRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
            }
            if (ch.devOnly) {
                chOverwrites.push({ id: everyone.id, deny: [PermissionsBitField.Flags.ViewChannel] });
                if (devRole) chOverwrites.push({ id: devRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
                if (adminRole) chOverwrites.push({ id: adminRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
            }

            const channel = await guild.channels.create({
                name: ch.name,
                type: chType,
                parent: category.id,
                topic: ch.text || '',
                permissionOverwrites: chOverwrites.length > 0 ? chOverwrites : undefined,
            });
            console.log(`    #${ch.name}`);
        }
    }

    console.log('\n✅ Server setup complete!');
    console.log('\nRecommended roles to create:');
    console.log('  Admin - server administrators');
    console.log('  Staff - moderator/helper team');
    console.log('  Executive - director/owner team');
    console.log('  Developer - script developers');
    process.exit(0);
});

client.login(config.token).catch(err => {
    console.error('Login failed:', err.message);
    process.exit(1);
});
