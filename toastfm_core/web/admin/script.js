let pendingCb = {};
let cbId = 0;

function adminApi(endpoint, method, data) {
    return new Promise((resolve) => {
        const id = ++cbId;
        pendingCb[id] = resolve;
        fetch('https://toastfm_core/adminApi', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ endpoint, method, data }),
        }).then(r => r.json()).then(r => {
            if (pendingCb[id]) { pendingCb[id](r); delete pendingCb[id]; }
        });
    });
}

let economyChart = null;
let transactionsChart = null;

function login() {
    document.getElementById('login-error').classList.add('hidden');
    checkAuth();
}

function logout() {
    document.getElementById('login-screen').classList.remove('hidden');
    document.getElementById('main-screen').classList.add('hidden');
}

function showError(msg) {
    const el = document.getElementById('login-error');
    el.textContent = msg;
    el.classList.remove('hidden');
}

async function checkAuth() {
    const data = await adminApi('health');
    if (data.body && data.body.status === 'ok') {
        document.getElementById('login-screen').classList.add('hidden');
        document.getElementById('main-screen').classList.remove('hidden');
        document.getElementById('api-status').textContent = 'Online v' + (data.body.version || '');
        document.getElementById('api-status').className = 'status-badge online';
        loadDashboard();
        loadPlayers();
        loadHistory();
        loadCommands();
    } else {
        showError('Not authorized - you must be an admin in-game');
    }
}

// Tab switching
document.querySelectorAll('.tab').forEach(tab => {
    tab.addEventListener('click', () => {
        document.querySelectorAll('.tab').forEach(t => t.classList.remove('active'));
        tab.classList.add('active');
        document.querySelectorAll('.tab-pane').forEach(p => p.classList.remove('active'));
        document.getElementById('tab-' + tab.dataset.tab).classList.add('active');
    });
});

// Dashboard
async function loadDashboard() {
    const res = await adminApi('economy');
    const data = res.body || {};
    document.getElementById('stat-players').textContent = data.playerCount || 0;
    document.getElementById('stat-total-money').textContent = '$' + ((data.moneySupply && data.moneySupply.total) || 0).toLocaleString();
    document.getElementById('stat-cash').textContent = '$' + ((data.moneySupply && data.moneySupply.cash) || 0).toLocaleString();
    document.getElementById('stat-bank').textContent = '$' + ((data.moneySupply && data.moneySupply.bank) || 0).toLocaleString();

    const tbody = document.querySelector('#top-players-table tbody');
    tbody.innerHTML = '';
    if (data.topPlayers) {
        data.topPlayers.filter(Boolean).forEach((p, i) => {
            tbody.innerHTML += `<tr><td>${i + 1}</td><td>${p.name}</td><td>$${p.total.toLocaleString()}</td></tr>`;
        });
    }
}

async function loadPlayers() {
    const res = await adminApi('players');
    const data = res.body || {};
    document.getElementById('stat-players').textContent = data.total || 0;

    const tbody = document.querySelector('#players-table tbody');
    if (!data.players) return;
    tbody.innerHTML = data.players.map(p => `
        <tr>
            <td>${p.source}</td>
            <td>${p.name}</td>
            <td>${p.citizenid}</td>
            <td>${p.job}</td>
            <td>${p.gang}</td>
            <td>$${(p.cash || 0).toLocaleString()}</td>
            <td>$${(p.bank || 0).toLocaleString()}</td>
            <td><button class="btn-sm" onclick="playerActions(${p.source})">View</button></td>
        </tr>
    `).join('');
}

function playerActions(src) {
    alert('Player ' + src);
}

// Search
document.getElementById('player-search').addEventListener('input', function() {
    const q = this.value.toLowerCase();
    document.querySelectorAll('#players-table tbody tr').forEach(row => {
        row.style.display = row.textContent.toLowerCase().includes(q) ? '' : 'none';
    });
});

// Economy History
async function loadHistory() {
    const days = document.getElementById('history-days').value;
    const res = await adminApi('economy/history', 'GET', { days });
    const data = res.body || {};

    const tbody = document.querySelector('#transactions-table tbody');
    if (!data.history) return;
    tbody.innerHTML = data.history.map(r => `
        <tr>
            <td>${r.day}</td>
            <td>${r.type}</td>
            <td>$${parseInt(r.total).toLocaleString()}</td>
            <td>${r.count}</td>
        </tr>
    `).join('');

    const labels = [...new Set(data.history.map(r => r.day))].sort();
    const deposits = labels.map(d => {
        const row = data.history.find(r => r.day === d && (r.type === 'deposit' || r.type === 'transfer_in'));
        return row ? parseInt(row.total) : 0;
    });
    const withdrawals = labels.map(d => {
        const row = data.history.find(r => r.day === d && (r.type === 'withdrawal' || r.type === 'transfer_out'));
        return row ? parseInt(row.total) : 0;
    });

    if (transactionsChart) transactionsChart.destroy();
    transactionsChart = new Chart(document.getElementById('transactions-chart'), {
        type: 'bar',
        data: {
            labels: labels,
            datasets: [
                { label: 'Deposits', data: deposits, backgroundColor: '#22c55e' },
                { label: 'Withdrawals', data: withdrawals, backgroundColor: '#ef4444' },
            ],
        },
        options: {
            responsive: true,
            plugins: {
                title: { display: true, text: 'Transaction History', color: '#e2e8f0' },
                legend: { labels: { color: '#94a3b8' } },
            },
            scales: {
                x: { ticks: { color: '#94a3b8' }, grid: { color: '#1e293b' } },
                y: { ticks: { color: '#94a3b8', callback: v => '$' + v.toLocaleString() }, grid: { color: '#1e293b' } },
            },
        },
    });
}

// Commands
async function executeCommand() {
    const input = document.getElementById('command-input');
    const output = document.getElementById('command-output');
    const res = await adminApi('command', 'POST', { command: input.value });
    output.textContent = JSON.stringify(res.body || res, null, 2);
    output.classList.remove('hidden');
}

async function loadCommands() {
    const res = await adminApi('commands');
    const data = res.body || {};
    const list = document.getElementById('command-list');
    if (data.available) {
        list.innerHTML = data.available.map(c => `<li><code>${c.command} ${c.params}</code> — ${c.description}</li>`).join('');
    }
}

// Announcements
async function sendAnnouncement() {
    const title = document.getElementById('announce-title').value;
    const message = document.getElementById('announce-message').value;
    const output = document.getElementById('announce-output');
    const res = await adminApi('announce', 'POST', { title, message });
    output.textContent = 'Sent: ' + JSON.stringify(res.body || res);
    output.classList.remove('hidden');
    document.getElementById('announce-message').value = '';
}

// Init - auto-check auth
checkAuth();
