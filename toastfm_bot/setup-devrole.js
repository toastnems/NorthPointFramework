const { Client, GatewayIntentBits, PermissionsBitField } = require('discord.js');
const config = require('./config');

const client = new Client({ intents: [GatewayIntentBits.Guilds, GatewayIntentBits.GuildMembers] });

client.once('ready', async () => {
    console.log(`Connected as ${client.user.tag}`);
    const guild = await client.guilds.fetch(config.guildId);
    if (!guild) { console.error('Guild not found'); process.exit(1); }
    console.log(`Setting up Developer role in: ${guild.name}`);

    const directorRole = guild.roles.cache.find(r => r.name === 'Director');

    // Create or update Developer role
    let devRole = guild.roles.cache.find(r => r.name === 'Developer');
    if (devRole) {
        await devRole.edit({
            color: 0x00FF00,
            hoist: true,
            permissions: [PermissionsBitField.Flags.Administrator],
            mentionable: true,
            reason: 'Developer - full access',
        });
        console.log(`  Updated existing Developer role: ${devRole.id}`);
    } else {
        devRole = await guild.roles.create({
            name: 'Developer',
            color: 0x00FF00,
            hoist: true,
            permissions: [PermissionsBitField.Flags.Administrator],
            mentionable: true,
            reason: 'Developer - full access',
        });
        console.log(`  Created Developer role: ${devRole.id}`);
    }

    // Move Developer above Director if Director exists
    if (directorRole) {
        await devRole.setPosition(directorRole.position - 1, { reason: 'Developer must be above Director' });
        console.log(`  Moved Developer above Director`);
    }

    console.log(`\n✅ Done! Developer role has Administrator and is above Director.`);
    process.exit(0);
});

client.login(config.token).catch(err => {
    console.error('Login failed:', err.message);
    process.exit(1);
});
