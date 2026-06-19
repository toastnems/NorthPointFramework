const { Client, GatewayIntentBits, PermissionsBitField } = require('discord.js');
const config = require('./config');

const client = new Client({ intents: [GatewayIntentBits.Guilds, GatewayIntentBits.GuildMembers] });

const roleDefinitions = {
    Owner: {
        color: 0xFF0000,
        hoist: true,
        permissions: [PermissionsBitField.Flags.Administrator],
        mentionable: true,
        reason: 'Server owner - full access',
    },
    Director: {
        color: 0x9B59B6,
        hoist: true,
        permissions: [PermissionsBitField.Flags.Administrator],
        mentionable: true,
        reason: 'Server director - full access',
    },
    'Server Management': {
        color: 0x3498DB,
        hoist: true,
        permissions: [
            PermissionsBitField.Flags.ViewChannel,
            PermissionsBitField.Flags.SendMessages,
            PermissionsBitField.Flags.ManageChannels,
            PermissionsBitField.Flags.ManageRoles,
            PermissionsBitField.Flags.KickMembers,
            PermissionsBitField.Flags.BanMembers,
            PermissionsBitField.Flags.ModerateMembers,
            PermissionsBitField.Flags.ManageMessages,
            PermissionsBitField.Flags.MentionEveryone,
        ],
        mentionable: true,
        reason: 'Server management team',
    },
    Support: {
        color: 0x2ECC71,
        hoist: true,
        permissions: [
            PermissionsBitField.Flags.ViewChannel,
            PermissionsBitField.Flags.SendMessages,
            PermissionsBitField.Flags.ReadMessageHistory,
            PermissionsBitField.Flags.KickMembers,
            PermissionsBitField.Flags.ManageMessages,
            PermissionsBitField.Flags.MuteMembers,
            PermissionsBitField.Flags.DeafenMembers,
        ],
        mentionable: true,
        reason: 'Support team - moderate and help',
    },
    'Trial Support': {
        color: 0x1ABC9C,
        hoist: true,
        permissions: [
            PermissionsBitField.Flags.ViewChannel,
            PermissionsBitField.Flags.SendMessages,
            PermissionsBitField.Flags.ReadMessageHistory,
            PermissionsBitField.Flags.MuteMembers,
            PermissionsBitField.Flags.DeafenMembers,
        ],
        mentionable: true,
        reason: 'Trial support staff',
    },
};

client.once('ready', async () => {
    console.log(`Connected as ${client.user.tag}`);
    const guild = await client.guilds.fetch(config.guildId);
    if (!guild) { console.error('Guild not found'); process.exit(1); }
    console.log(`Setting up roles in: ${guild.name}`);

    // Delete old roles if they exist (Admin, Staff, Executive, Developer)
    const oldRoleNames = ['Admin', 'Staff', 'Executive', 'Developer'];
    for (const role of guild.roles.cache.values()) {
        if (oldRoleNames.includes(role.name) && role.editable) {
            await role.delete('Replaced by new role structure').catch(() => {});
            console.log(`  Deleted old role: ${role.name}`);
        }
    }

    // Create new roles
    const createdRoles = {};
    for (const [name, def] of Object.entries(roleDefinitions)) {
        const existing = guild.roles.cache.find(r => r.name === name);
        if (existing) {
            console.log(`  Role already exists: ${name}`);
            createdRoles[name] = existing;
            continue;
        }
        const role = await guild.roles.create({
            name,
            color: def.color,
            hoist: def.hoist,
            permissions: def.permissions,
            mentionable: def.mentionable,
            reason: def.reason,
        });
        createdRoles[name] = role;
        console.log(`  Created role: ${name} (${role.id})`);
    }

    // Now update channel permission overwrites for restricted categories
    const everyone = guild.roles.everyone;
    const ownerRole = createdRoles.Owner;
    const directorRole = createdRoles.Director;
    const mgmtRole = createdRoles['Server Management'];
    const supportRole = createdRoles.Support;
    const trialRole = createdRoles['Trial Support'];

    // Build category access maps
    // Staff/Logs: mgmt + support + trial can view
    // Executive: owner + director + mgmt
    // Development: owner + director + mgmt

    const allChannels = await guild.channels.fetch();
    for (const [, channel] of allChannels) {
        if (!channel.isTextBased() && channel.type !== 4) continue; // skip voice etc for overwrite updates

        const parent = channel.parent;
        const catName = parent ? parent.name : '';
        const isStaff = catName.includes('STAFF');
        const isLogs = catName.includes('FIVEM LOGS');
        const isExec = catName.includes('EXECUTIVE');
        const isDev = catName.includes('DEVELOPMENT');

        if (!isStaff && !isLogs && !isExec && !isDev) continue;

        const overwrites = [];

        // Inherit base: everyone denied by default (category already has this)
        // Just add role-level access

        if (isStaff) {
            overwrites.push({ id: mgmtRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
            overwrites.push({ id: supportRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
            overwrites.push({ id: trialRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
        }

        if (isLogs) {
            overwrites.push({ id: mgmtRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
            overwrites.push({ id: supportRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
            // Trial Support CANNOT see Fivem Logs
        }

        if (isExec) {
            overwrites.push({ id: ownerRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
            overwrites.push({ id: directorRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
            overwrites.push({ id: mgmtRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
        }

        if (isDev) {
            overwrites.push({ id: ownerRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
            overwrites.push({ id: directorRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
            overwrites.push({ id: mgmtRole.id, allow: [PermissionsBitField.Flags.ViewChannel] });
        }

        await channel.permissionOverwrites.set(overwrites, 'Updated for new role structure').catch(() => {});
    }

    console.log('\n✅ Roles and permissions set up!');
    console.log('\nCreated roles:');
    for (const [name, role] of Object.entries(createdRoles)) {
        console.log(`  ${role.name} (${role.id})`);
    }
    console.log('\nChannel permissions updated');
    process.exit(0);
});

client.login(config.token).catch(err => {
    console.error('Login failed:', err.message);
    process.exit(1);
});
