let playerData = null;
let transactions = [];
let balanceHistory = [];
let isATM = false;
let chartInstance = null;
let pinInput = '';

const BankApp = {
    init() {
        this.cacheElements();
        this.bindEvents();
    },

    cacheElements() {
        this.ui = document.getElementById('bank-ui');
        this.bankName = document.getElementById('bank-name');
        this.atmBadge = document.getElementById('atm-badge');
        this.cardNumber = document.getElementById('card-number');
        this.cardName = document.getElementById('card-name');
        this.cardBalance = document.getElementById('card-balance');
        this.savingsCard = document.getElementById('savings-card');
        this.savingsNumber = document.getElementById('savings-number');
        this.savingsName = document.getElementById('savings-name');
        this.savingsBalance = document.getElementById('savings-balance');
        this.cashOnHand = document.getElementById('cash-on-hand');
        this.txList = document.getElementById('transaction-list');
        this.savingsStatus = document.getElementById('savings-status');
        this.savingsActive = document.getElementById('savings-active');
        this.savingsActiveBalance = document.getElementById('savings-active-balance');
        this.pinModal = document.getElementById('pin-modal');
        this.pinError = document.getElementById('pin-error');

        this.tabs = document.querySelectorAll('.tab');
        this.contents = document.querySelectorAll('.tab-content');
    },

    bindEvents() {
        document.getElementById('close-bank').onclick = () => this.close();
        document.getElementById('deposit-btn').onclick = () => this.deposit();
        document.getElementById('withdraw-btn').onclick = () => this.withdraw();
        document.getElementById('transfer-btn').onclick = () => this.transfer();
        document.getElementById('clear-history').onclick = () => this.clearHistory();
        document.getElementById('qa-deposit').onclick = () => this.switchTab('deposit');
        document.getElementById('qa-withdraw').onclick = () => this.switchTab('withdraw');
        document.getElementById('open-savings').onclick = () => this.openSavings();
        document.getElementById('savings-to-checking').onclick = () => this.savingsTransfer('savings', 'checking');
        document.getElementById('checking-to-savings').onclick = () => this.savingsTransfer('checking', 'savings');
        document.getElementById('close-savings').onclick = () => this.closeSavings();

        // Preset buttons
        document.querySelectorAll('.preset-btn').forEach(btn => {
            btn.onclick = () => {
                const parent = btn.closest('.tab-content');
                const input = parent.querySelector('input[type="number"]');
                if (input) input.value = btn.dataset.amount;
            };
        });

        // Tab switching
        this.tabs.forEach(tab => {
            tab.onclick = () => this.switchTab(tab.dataset.tab);
        });

        // PIN modal
        document.querySelectorAll('.num-btn[data-num]').forEach(btn => {
            btn.onclick = () => this.pinInput(btn.dataset.num);
        });
        document.getElementById('pin-clear').onclick = () => this.pinClear();
        document.getElementById('pin-enter').onclick = () => this.pinSubmit();
        document.getElementById('pin-skip').onclick = () => this.closePinModal();

        // ESC to close
        document.addEventListener('keydown', (e) => {
            if (e.key === 'Escape') {
                if (!this.pinModal.classList.contains('hidden')) {
                    this.closePinModal();
                } else if (!this.ui.classList.contains('hidden')) {
                    this.close();
                }
            }
        });

        // NUI messages
        window.addEventListener('message', (e) => {
            const data = e.data;
            switch (data.type) {
                case 'openBank':
                    this.open(data);
                    break;
                case 'pinSetupSuccess':
                    this.handlePinSuccess(data.pin);
                    break;
                case 'closeBank':
                    this.close();
                    break;
            }
        });
    },

    open(data) {
        playerData = data.playerData;
        transactions = data.transactions || [];
        balanceHistory = data.balanceHistory || [];
        isATM = data.isATM || false;

        this.bankName.textContent = data.bankName || 'ToastFM Bank';
        this.atmBadge.classList.toggle('hidden', !isATM);

        this.updateCards();
        this.renderTransactions();
        this.renderChart();

        if (isATM) {
            this.switchTab('withdraw');
        } else {
            this.switchTab('overview');
        }

        // Show PIN setup if no PIN
        if (!playerData.hasPin && !isATM) {
            this.openPinModal();
        }

        this.ui.classList.remove('hidden');
    },

    updateCards() {
        this.cardNumber.textContent = playerData.accountNumber || '****-****-****-0000';
        this.cardName.textContent = playerData.name || 'Unknown';
        this.cardBalance.textContent = '$' + this.fmt(playerData.balance || 0);

        this.cashOnHand.textContent = 'Cash on hand: $' + this.fmt(playerData.cash || 0);

        if (playerData.hasSavings) {
            this.savingsCard.classList.remove('hidden');
            this.savingsNumber.textContent = playerData.accountNumber || '****-****-****-0000';
            this.savingsName.textContent = playerData.name || 'Unknown';
            this.savingsBalance.textContent = '$' + this.fmt(playerData.savingsBalance || 0);
            this.savingsStatus.classList.add('hidden');
            this.savingsActive.classList.remove('hidden');
            this.savingsActiveBalance.textContent = '$' + this.fmt(playerData.savingsBalance || 0);
        } else {
            this.savingsCard.classList.add('hidden');
            this.savingsStatus.classList.remove('hidden');
            this.savingsActive.classList.add('hidden');
        }
    },

    renderTransactions() {
        if (!transactions || transactions.length === 0) {
            this.txList.innerHTML = '<div class="loading" style="padding: 20px 0;">No transactions yet</div>';
            return;
        }

        this.txList.innerHTML = transactions.map(tx => {
            const amount = tx.type === 'withdrawal' || tx.type === 'transfer_out' || tx.type === 'fee'
                ? -Math.abs(tx.amount) : Math.abs(tx.amount);
            const cls = tx.type === 'deposit' || tx.type === 'transfer_in' ? 'deposit' :
                       tx.type === 'withdrawal' || tx.type === 'transfer_out' ? 'withdrawal' : 'transfer';
            const icon = tx.type === 'deposit' ? 'fa-arrow-down' :
                        tx.type === 'withdrawal' ? 'fa-arrow-up' :
                        tx.type === 'transfer_in' ? 'fa-arrow-left' :
                        tx.type === 'transfer_out' ? 'fa-arrow-right' : 'fa-exchange-alt';
            const date = tx.date ? tx.date.substring(0, 19).replace('T', ' ') : '';

            return `<div class="tx-item">
                <div class="tx-info">
                    <div class="tx-icon ${cls}"><i class="fas ${icon}"></i></div>
                    <div class="tx-details">
                        <h4>${tx.description || tx.type}</h4>
                        <p>${date}</p>
                    </div>
                </div>
                <div class="tx-amount ${amount >= 0 ? 'positive' : 'negative'}">${amount >= 0 ? '+' : '-'}$${this.fmt(Math.abs(amount))}</div>
            </div>`;
        }).join('');
    },

    renderChart() {
        if (!balanceHistory || balanceHistory.length === 0) return;

        const canvas = document.getElementById('balanceChart');
        if (chartInstance) {
            chartInstance.destroy();
            chartInstance = null;
        }

        const labels = balanceHistory.map(h => {
            const d = new Date(h.date + 'T00:00:00');
            const today = new Date();
            const yesterday = new Date(today); yesterday.setDate(yesterday.getDate() - 1);
            if (d.toDateString() === today.toDateString()) return 'Today';
            if (d.toDateString() === yesterday.toDateString()) return 'Yesterday';
            return d.toLocaleDateString('en-US', { month: 'short', day: 'numeric' });
        });
        const data = balanceHistory.map(h => h.balance);

        chartInstance = new Chart(canvas, {
            type: 'line',
            data: {
                labels,
                datasets: [{
                    label: 'Balance',
                    data,
                    borderColor: '#4ade80',
                    backgroundColor: 'rgba(74,222,128,0.1)',
                    borderWidth: 2,
                    fill: true,
                    tension: 0.4,
                    pointRadius: 0,
                    pointHoverRadius: 5,
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: { display: false },
                    tooltip: {
                        backgroundColor: 'rgba(15,15,26,0.95)',
                        titleColor: '#fff',
                        bodyColor: '#4ade80',
                        borderColor: '#2a2a4a',
                        borderWidth: 1,
                        cornerRadius: 8,
                    }
                },
                scales: {
                    x: { grid: { display: false }, ticks: { color: '#475569' } },
                    y: { display: false }
                }
            }
        });
    },

    switchTab(name) {
        this.tabs.forEach(t => {
            t.classList.toggle('active', t.dataset.tab === name);
        });
        this.contents.forEach(c => {
            c.classList.toggle('active', c.id === 'tab-' + name);
        });
        if (name === 'history') this.refreshTransactions();
        if (name === 'overview' && balanceHistory) {
            setTimeout(() => this.renderChart(), 50);
        }
    },

    deposit() {
        const amt = parseInt(document.getElementById('deposit-amount').value);
        if (!amt || amt <= 0) return;
        fetch('https://toastfm_core/deposit', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ amount: amt })
        }).then(() => this.refreshData());
    },

    withdraw() {
        const amt = parseInt(document.getElementById('withdraw-amount').value);
        if (!amt || amt <= 0) return;
        fetch('https://toastfm_core/withdraw', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ amount: amt })
        }).then(() => this.refreshData());
    },

    transfer() {
        const target = parseInt(document.getElementById('transfer-target').value);
        const amt = parseInt(document.getElementById('transfer-amount').value);
        if (!target || !amt || amt <= 0) return;
        fetch('https://toastfm_core/transfer', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ targetId: target, amount: amt })
        }).then(() => this.refreshData());
    },

    openSavings() {
        fetch('https://toastfm_core/openSavingsAccount', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({})
        }).then(r => r.json()).then(d => {
            playerData = d;
            this.updateCards();
        });
    },

    savingsTransfer(from, to) {
        const amt = parseInt(document.getElementById('savings-transfer-amount').value);
        if (!amt || amt <= 0) return;
        fetch('https://toastfm_core/transferBetweenAccounts', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ fromAccount: from, toAccount: to, amount: amt })
        }).then(() => this.refreshData());
    },

    closeSavings() {
        if (!confirm('Close savings account? Remaining balance will be transferred to checking.')) return;
        fetch('https://toastfm_core/closeSavingsAccount', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({})
        }).then(r => r.json()).then(d => {
            playerData = d;
            this.updateCards();
        });
    },

    clearHistory() {
        if (!confirm('Clear all transaction history?')) return;
        fetch('https://toastfm_core/clearAllTransactions', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({})
        }).then(() => {
            transactions = [];
            this.renderTransactions();
        });
    },

    refreshData() {
        fetch('https://toastfm_core/getPlayerData', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({})
        }).then(r => r.json()).then(d => {
            playerData = d;
            this.updateCards();
        });
        this.refreshTransactions();
    },

    refreshTransactions() {
        fetch('https://toastfm_core/getTransactions', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({})
        }).then(r => r.json()).then(d => {
            transactions = d;
            this.renderTransactions();
        });
        fetch('https://toastfm_core/getBalanceHistory', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({})
        }).then(r => r.json()).then(d => {
            balanceHistory = d;
        });
    },

    close() {
        this.ui.classList.add('hidden');
        this.closePinModal();
        fetch('https://toastfm_core/closeBank', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({})
        });
    },

    // PIN
    openPinModal() {
        this.pinModal.classList.remove('hidden');
        pinInput = '';
        this.updatePinDots();
    },

    closePinModal() {
        this.pinModal.classList.add('hidden');
        pinInput = '';
        this.pinError.classList.add('hidden');
        this.updatePinDots();
    },

    pinInput(num) {
        if (pinInput.length < 4) {
            pinInput += num;
            this.updatePinDots();
        }
    },

    pinClear() {
        pinInput = pinInput.slice(0, -1);
        this.updatePinDots();
    },

    pinSubmit() {
        if (pinInput.length !== 4) return;
        fetch('https://toastfm_core/setupPin', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ pin: pinInput })
        });
    },

    handlePinSuccess(pin) {
        playerData.hasPin = true;
        this.closePinModal();
    },

    updatePinDots() {
        for (let i = 0; i < 4; i++) {
            const dot = document.getElementById('pin-' + i);
            if (dot) dot.classList.toggle('filled', i < pinInput.length);
        }
    },

    fmt(n) {
        return n.toLocaleString('en-US');
    }
};

BankApp.init();
