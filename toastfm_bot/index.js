const { Client, GatewayIntentBits, ChannelType, EmbedBuilder, ActivityType } = require('discord.js');
const fetch = require('node-fetch');
const config = require('./config');

const client = new Client({
    intents: [
        GatewayIntentBits.Guilds,
        GatewayIntentBits.GuildMessages,
        GatewayIntentBits.MessageContent,
        GatewayIntentBits.GuildMembers,
    ],
});

let channels = {};
let lastEventId = 0;

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------
async function api(path, opts = {}) {
    const url = config.apiUrl + path;
    const headers = { 'Content-Type': 'application/json' };
    if (config.apiKey) headers['Authorization'] = `Bearer ${config.apiKey}`;
    const res = await fetch(url, { headers, ...opts });
    return res.json();
}

// ---------------------------------------------------------------------------
// Channel Management
// ---------------------------------------------------------------------------
async function ensureChannels(guild) {
    const textChannels = guild.channels.cache.filter(c => c.type === ChannelType.GuildText);
    for (const [key, name] of Object.entries(config.channels)) {
        const channel = textChannels.find(c => c.name === name);
        if (channel) {
            channels[key] = channel;
            console.log(`  Found #${channel.name} (${channel.id})`);
        } else {
            console.log(`  \u26A0 Channel #${name} not found`);
        }
    }
}

// ---------------------------------------------------------------------------
// Discord -> FiveM relay (from #general-chat)
// ---------------------------------------------------------------------------
async function setupChatRelay() {
    if (!channels.chat) return;
    client.on('messageCreate', async (message) => {
        if (message.author.bot) return;
        if (message.channel.id !== channels.chat.id) return;
        const text = message.content;
        if (!text || text.startsWith('/')) return;
        const author = message.member?.displayName || message.author.username;
        await api('/api/chat/send', {
            method: 'POST',
            body: JSON.stringify({ author, text }),
        }).catch(() => {});
    });
}

// ---------------------------------------------------------------------------
// FiveM -> Discord event routing to log channels
// ---------------------------------------------------------------------------
const eventEmoji = {
    chat: '\uD83D\uDCAC', join: '\u2705', leave: '\uD83D\uDEAA',
    banking: '\uD83C\uDFE6', admin: '\uD83D\uDD27',
};

async function pollEvents() {
    try {
        const data = await api(`/api/events?since=${lastEventId}`);
        if (!data || !data.events || data.events.length === 0) return;
        lastEventId = data.lastId || lastEventId;

        for (const ev of data.events) {
            const emoji = eventEmoji[ev.type] || '\u2139\uFE0F';

            if (ev.type === 'chat') {
                const target = channels.chatLog;
                if (target) await target.send(`**${ev.playerName}**: ${ev.data?.message || ev.data?.text || ''}`).catch(() => {});
            } else if (ev.type === 'join') {
                const target = channels.connectLog;
                if (target) await target.send(`${emoji} **${ev.playerName}** joined the server (\`${ev.citizenid}\`)`).catch(() => {});
            } else if (ev.type === 'leave') {
                const target = channels.connectLog;
                const reason = ev.data || 'Disconnected';
                if (target) await target.send(`${emoji} **${ev.playerName}** left the server — ${reason}`).catch(() => {});
            } else if (ev.type === 'banking') {
                const target = channels.moneyLog;
                if (target && ev.data) {
                    const embed = new EmbedBuilder()
                        .setColor(0xf59e0b)
                        .setTitle('Banking Transaction')
                        .setDescription(`**${ev.playerName}** (\`${ev.citizenid}\`)`)
                        .addFields(
                            { name: 'Type', value: ev.data.transactionType || 'N/A', inline: true },
                            { name: 'Amount', value: `$${parseFloat(ev.data.amount || 0).toLocaleString()}`, inline: true },
                            { name: 'Balance', value: `$${parseFloat(ev.data.balance || 0).toLocaleString()}`, inline: true },
                        )
                        .setTimestamp();
                    await target.send({ embeds: [embed] }).catch(() => {});
                }
            } else if (ev.type === 'admin') {
                const target = channels.adminLog;
                if (target && ev.data) {
                    const embed = new EmbedBuilder()
                        .setColor(0xf97316)
                        .setTitle('Admin Action')
                        .setDescription(`**${ev.playerName}** (\`${ev.citizenid}\`)`)
                        .addFields(
                            Object.entries(ev.data).map(([k, v]) => ({
                                name: k.charAt(0).toUpperCase() + k.slice(1),
                                value: String(v),
                                inline: true,
                            }))
                        )
                        .setTimestamp();
                    await target.send({ embeds: [embed] }).catch(() => {});
                }
            } else {
                const target = channels.adminLog;
                if (target) await target.send(`${emoji} **${ev.type}** — ${ev.playerName}: ${JSON.stringify(ev.data)}`).catch(() => {});
            }
        }
    } catch (err) {
        // Server offline, silently retry
    }
}

// ---------------------------------------------------------------------------
// Role Sync
// ---------------------------------------------------------------------------
async function syncRoles() {
    try {
        const data = await api('/api/players');
        if (!data || !data.players) return;
        const guild = await client.guilds.fetch(config.guildId);
        if (!guild) return;

        for (const player of data.players) {
            const member = guild.members.cache.find(m =>
                m.displayName.toLowerCase() === player.name.toLowerCase() ||
                m.user.username.toLowerCase() === player.name.toLowerCase()
            );
            if (!member) continue;

            const adminGroup = player.adminGroup || 'user';
            const targetRoleName = config.roleMapping[adminGroup];
            if (!targetRoleName) continue;

            const targetRole = guild.roles.cache.find(r => r.name === targetRoleName);
            if (!targetRole) continue;

            const adminRoleNames = [...new Set(Object.values(config.roleMapping))];
            for (const role of member.roles.cache.values()) {
                if (adminRoleNames.includes(role.name) && role.name !== targetRoleName) {
                    await member.roles.remove(role).catch(() => {});
                }
            }
            if (!member.roles.cache.has(targetRole.id)) {
                await member.roles.add(targetRole).catch(() => {});
            }
        }
    } catch (err) {
        // ignore
    }
}

// ---------------------------------------------------------------------------
// Player count status
// ---------------------------------------------------------------------------
async function updatePlayerCount() {
    try {
        const data = await api('/api/players');
        const count = data.total || 0;
        client.user.setPresence({
            activities: [{ name: `${count} player${count === 1 ? '' : 's'}`, type: ActivityType.Watching }],
            status: 'online',
        });
    } catch (err) {
        // Server offline — show zero
        client.user.setPresence({
            activities: [{ name: `0 players`, type: ActivityType.Watching }],
            status: 'idle',
        });
    }
}

// ---------------------------------------------------------------------------
// Slash Commands
// ---------------------------------------------------------------------------
async function registerCommands(guild) {
    const commands = [
        { name: 'players', description: 'Show online player count and list' },
        { name: 'economy', description: 'Show server economy stats' },
        {
            name: 'announce',
            description: 'Send an announcement to the server',
            options: [{ name: 'message', description: 'The announcement text', type: 3, required: true }],
        },
        {
            name: 'command',
            description: 'Execute a server command',
            options: [{ name: 'cmd', description: 'The command to run', type: 3, required: true }],
        },
    ];
    await guild.commands.set(commands);
    console.log('  Slash commands registered');
}

client.on('interactionCreate', async (interaction) => {
    if (!interaction.isCommand()) return;
    await interaction.deferReply({ ephemeral: true });
    try {
        switch (interaction.commandName) {
            case 'players': {
                const data = await api('/api/players');
                const embed = new EmbedBuilder()
                    .setColor(0x5865F2)
                    .setTitle(`Players Online: ${data.total || 0}`)
                    .setDescription(
                        (data.players || []).map(p =>
                            `\`${p.source}\` **${p.name}** — ${p.job} | $${(p.cash || 0).toLocaleString()}`
                        ).join('\n') || 'No players online'
                    )
                    .setTimestamp();
                await interaction.editReply({ embeds: [embed] });
                break;
            }
            case 'economy': {
                const data = await api('/api/economy');
                const embed = new EmbedBuilder()
                    .setColor(0xf59e0b)
                    .setTitle('Economy Summary')
                    .addFields(
                        { name: 'Players', value: String(data.playerCount || 0), inline: true },
                        { name: '\uD83D\uDCB0 Cash', value: `$${((data.moneySupply?.cash) || 0).toLocaleString()}`, inline: true },
                        { name: '\uD83C\uDFE6 Bank', value: `$${((data.moneySupply?.bank) || 0).toLocaleString()}`, inline: true },
                        { name: '\u20BF Crypto', value: `$${((data.moneySupply?.crypto) || 0).toLocaleString()}`, inline: true },
                        { name: '\uD83D\uDCCA Total', value: `$${((data.moneySupply?.total) || 0).toLocaleString()}`, inline: true },
                    )
                    .setTimestamp();
                if (data.topPlayers && data.topPlayers.length > 0) {
                    embed.addFields({
                        name: '\uD83E\uDD47 Richest',
                        value: data.topPlayers.slice(0, 3).map((p, i) =>
                            `${i + 1}. **${p.name}** — $${p.total.toLocaleString()}`
                        ).join('\n'),
                    });
                }
                await interaction.editReply({ embeds: [embed] });
                break;
            }
            case 'announce': {
                const message = interaction.options.getString('message');
                await api('/api/admin/announcement', {
                    method: 'POST',
                    body: JSON.stringify({ message, title: 'Discord Announcement' }),
                });
                if (channels.announcements) {
                    await channels.announcements.send(`\uD83D\uDCE2 **${message}**`);
                }
                await interaction.editReply({ content: '\u2705 Announcement sent!' });
                break;
            }
            case 'command': {
                const cmd = interaction.options.getString('cmd');
                await api('/api/admin/command', {
                    method: 'POST',
                    body: JSON.stringify({ command: cmd }),
                });
                await interaction.editReply({ content: `\u2705 Executed: \`${cmd}\`` });
                break;
            }
        }
    } catch (err) {
        await interaction.editReply({ content: `\u274C Error: ${err.message}` });
    }
});

// ---------------------------------------------------------------------------
// Auto-role on member join
// ---------------------------------------------------------------------------
client.on('guildMemberAdd', async (member) => {
    if (!config.autoRole) return;
    const role = member.guild.roles.cache.find(r => r.name === config.autoRole);
    if (!role) {
        console.log(`  Auto-role role "${config.autoRole}" not found`);
        return;
    }
    await member.roles.add(role, 'Auto-role on join').catch(err => {
        console.log(`  Failed to assign auto-role to ${member.user.tag}: ${err.message}`);
    });
});

// ---------------------------------------------------------------------------
// Startup
// ---------------------------------------------------------------------------
client.once('ready', async () => {
    console.log(`\n\xE2\x9C\x85 toastfm bot logged in as ${client.user.tag}`);
    console.log(`   Guild ID: ${config.guildId}`);

    const guild = await client.guilds.fetch(config.guildId);
    if (!guild) {
        console.error('  Guild not found! Check GUILD_ID in config.');
        process.exit(1);
    }

    console.log('  Ensuring channels...');
    await ensureChannels(guild);

    console.log('  Registering commands...');
    await registerCommands(guild);

    console.log('  Setting up chat relay...');
    await setupChatRelay();

    console.log('  Starting poll loops...');
    setInterval(pollEvents, config.pollInterval);
    setInterval(syncRoles, 60000);
    setInterval(updatePlayerCount, 30000);

    await updatePlayerCount();

    console.log(`\n\xE2\x9C\x85 Bot ready! Channels:`);
    for (const [key, ch] of Object.entries(channels)) {
        console.log(`   #${ch.name} (${ch.id})`);
    }
});

client.login(config.token).catch(err => {
    console.error('Failed to login:', err.message);
    process.exit(1);
});
