const { Client, GatewayIntentBits, ChannelType, PermissionsBitField } = require('discord.js');
const config = require('./config');

const client = new Client({
    intents: [
        GatewayIntentBits.Guilds,
        GatewayIntentBits.GuildMembers,
    ],
});

const roleName = 'Northpoint';

client.once('ready', async () => {
    console.log(`Connected as ${client.user.tag}`);
    const guild = await client.guilds.fetch(config.guildId);
    if (!guild) { console.error('Guild not found'); process.exit(1); }
    console.log(`Setting up auto-role in: ${guild.name}\n`);

    // 1. Create Northpoint role if it doesn't exist
    let role = guild.roles.cache.find(r => r.name === roleName);
    if (!role) {
        role = await guild.roles.create({
            name: roleName,
            color: 0x5865F2,
            hoist: true,
            permissions: [],
            mentionable: false,
            reason: 'Auto-role for all members - grants basic access',
        });
        console.log(`  Created role: ${role.name} (${role.id})`);
    } else {
        console.log(`  Role already exists: ${role.name} (${role.id})`);
    }

    // 2. Assign to all existing non-bot members
    console.log('  Assigning to all existing members...');
    let assigned = 0;
    const members = await guild.members.fetch();
    for (const [, member] of members) {
        if (member.user.bot) continue;
        if (member.roles.cache.has(role.id)) continue;
        await member.roles.add(role, 'Bulk auto-role assignment').catch(() => {});
        assigned++;
        if (assigned % 10 === 0) process.stdout.write('.');
    }
    console.log(`\n  Assigned to ${assigned} members`);

    // 3. Update category permissions: give Northpoint role access to public categories
    console.log('  Updating public category permissions...');
    const everyone = guild.roles.everyone;
    const allChannels = await guild.channels.fetch();

    // Find all public categories by name prefix
    const publicPrefixes = ['📢', '🌎', '🚓', '💰', '🎫', '🎉', '🤖'];
    const publicCategories = [];

    for (const [, ch] of allChannels) {
        if (ch.type !== ChannelType.GuildCategory) continue;
        if (publicPrefixes.some(p => ch.name.startsWith(p))) {
            publicCategories.push(ch);
        }
    }

    for (const cat of publicCategories) {
        // Get existing overwrites, remove @everyone allow, add Northpoint allow
        const existingOverwrites = cat.permissionOverwrites.cache;
        const newOverwrites = [];

        for (const [, ov] of existingOverwrites) {
            if (ov.id === everyone.id) {
                // Replace @everyone allow with Northpoint role allow
                newOverwrites.push({
                    id: everyone.id,
                    deny: [PermissionsBitField.Flags.ViewChannel],
                });
                newOverwrites.push({
                    id: role.id,
                    allow: [PermissionsBitField.Flags.ViewChannel, PermissionsBitField.Flags.SendMessages, PermissionsBitField.Flags.ReadMessageHistory],
                });
            } else {
                // Keep existing role overwrites unchanged
                newOverwrites.push({ id: ov.id, allow: ov.allow, deny: ov.deny });
            }
        }

        await cat.permissionOverwrites.set(newOverwrites, 'Grant Northpoint role public access').catch(() => {});
        console.log(`    Updated: ${cat.name}`);
    }

    console.log(`\n✅ Auto-role setup complete!`);
    console.log(`  Role "${roleName}" created`);
    console.log(`  ${assigned} existing members assigned`);
    console.log(`  ${publicCategories.length} public categories updated`);
    process.exit(0);
});

client.login(config.token).catch(err => {
    console.error('Login failed:', err.message);
    process.exit(1);
});
