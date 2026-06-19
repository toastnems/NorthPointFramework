let items = [];
let selectedSlot = null;
let currentWeight = 0;
const maxSlots = 40;
const maxWeight = 24;

const InvApp = {
    init() {
        this.cacheElements();
        this.bindEvents();
    },

    cacheElements() {
        this.ui = document.getElementById('inv-ui');
        this.grid = document.getElementById('inv-grid');
        this.hotbar = document.getElementById('hotbar');
        this.weightFill = document.getElementById('weight-fill');
        this.weightText = document.getElementById('weight-text');
        this.itemInfo = document.getElementById('item-info');
        this.ctxMenu = document.getElementById('context-menu');
        this.giveModal = document.getElementById('give-modal');
        this.giveItemName = document.getElementById('give-item-name');
        this.giveAmount = document.getElementById('give-amount');
        this.playerList = document.getElementById('player-list');
    },

    bindEvents() {
        document.getElementById('close-inv').onclick = () => this.close();
        document.getElementById('ctx-use').onclick = () => { this.useItem(); this.hideCtxMenu(); };
        document.getElementById('ctx-drop').onclick = () => { this.dropItem(); this.hideCtxMenu(); };
        document.getElementById('ctx-give').onclick = () => { this.openGiveModal(); this.hideCtxMenu(); };
        document.getElementById('give-cancel').onclick = () => this.closeGiveModal();

        document.addEventListener('keydown', (e) => {
            if (e.key === 'Escape') {
                if (!this.giveModal.classList.contains('hidden')) this.closeGiveModal();
                else if (!this.ctxMenu.classList.contains('hidden')) this.hideCtxMenu();
                else this.close();
            }
        });

        // Close context menu on click outside
        document.addEventListener('click', (e) => {
            if (!this.ctxMenu.contains(e.target)) this.hideCtxMenu();
        });

        // NUI messages
        window.addEventListener('message', (e) => {
            const data = e.data;
            if (data.type === 'openInventory') {
                items = data.items || [];
                this.open();
            } else if (data.type === 'closeInventory') {
                this.close();
            } else if (data.type === 'updateInventory') {
                items = data.items || [];
                this.render();
            }
        });
    },

    open() {
        this.ui.classList.remove('hidden');
        this.render();
    },

    close() {
        this.ui.classList.add('hidden');
        this.hideCtxMenu();
        this.closeGiveModal();
        fetch('https://toastfm_core/closeInventory', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({})
        });
    },

    render() {
        this.renderGrid();
        this.renderHotbar();
        this.updateWeight();
        this.hideCtxMenu();
    },

    renderGrid() {
        if (!items || items.length === 0) {
            this.grid.innerHTML = '<div class="empty-slot">Empty inventory</div>';
            return;
        }

        this.grid.innerHTML = '';
        for (let i = 1; i <= maxSlots; i++) {
            const item = items.find(it => it.slot === i);
            const slotEl = document.createElement('div');
            slotEl.className = 'slot' + (item && item.name && item.name.startsWith('weapon') ? ' weapon' : '');
            slotEl.dataset.slot = i;

            if (item) {
                slotEl.innerHTML = `
                    <div class="item-icon"><i class="fas fa-box"></i></div>
                    <div class="item-name">${item.label || item.name}</div>
                    <div class="item-amount">${item.amount > 1 ? 'x' + item.amount : ''}</div>
                `;
                slotEl.onmouseenter = (e) => this.showItemInfo(item, e);
                slotEl.onmouseleave = () => this.clearItemInfo();
                slotEl.oncontextmenu = (e) => {
                    e.preventDefault();
                    selectedSlot = item.slot;
                    this.showCtxMenu(e.clientX, e.clientY);
                };
            }

            this.grid.appendChild(slotEl);
        }
    },

    renderHotbar() {
        this.hotbar.innerHTML = '';
        const hbSlots = 5;
        for (let i = 1; i <= hbSlots; i++) {
            const item = items.find(it => it.slot === i);
            const el = document.createElement('div');
            el.className = 'slot';
            el.style.minHeight = '50px';
            el.style.flex = '1';

            if (item) {
                el.innerHTML = `
                    <div class="item-icon" style="font-size: 18px;"><i class="fas fa-box"></i></div>
                    <div class="item-name" style="font-size: 10px;">${item.label || item.name}</div>
                    <div class="item-amount" style="font-size: 10px;">${item.amount > 1 ? 'x' + item.amount : ''}</div>
                `;
            }

            this.hotbar.appendChild(el);
        }
    },

    updateWeight() {
        currentWeight = 0;
        if (items) {
            items.forEach(it => {
                currentWeight += (it.weight || 1) * (it.amount || 1);
            });
        }
        const pct = Math.min(100, (currentWeight / maxWeight) * 100);
        this.weightFill.style.width = pct + '%';
        this.weightText.textContent = `${currentWeight.toFixed(1)} / ${maxWeight} kg`;
        this.weightFill.style.background = pct > 85 ? 'linear-gradient(90deg, #f59e0b, #ef4444)' :
                                           pct > 65 ? 'linear-gradient(90deg, #fbbf24, #f59e0b)' :
                                           'linear-gradient(90deg, #4ade80, #22c55e)';
    },

    showItemInfo(item, event) {
        const def = { name: item.name, label: item.label, weight: item.weight, description: item.description || '' };
        this.itemInfo.innerHTML = `
            <div class="item-detail-name">${def.label || def.name}</div>
            <div class="item-detail-desc">${def.description || 'No description'}</div>
            <div class="item-detail-weight">Weight: ${def.weight || 1}kg | Amount: ${item.amount}</div>
        `;
    },

    clearItemInfo() {
        this.itemInfo.innerHTML = '<span class="info-placeholder">Hover an item to see details</span>';
    },

    showCtxMenu(x, y) {
        this.ctxMenu.style.left = x + 'px';
        this.ctxMenu.style.top = y + 'px';
        this.ctxMenu.classList.remove('hidden');
    },

    hideCtxMenu() {
        this.ctxMenu.classList.add('hidden');
    },

    useItem() {
        if (!selectedSlot) return;
        fetch('https://toastfm_core/useItem', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ slot: selectedSlot })
        });
    },

    dropItem() {
        if (!selectedSlot) return;
        const item = items.find(it => it.slot === selectedSlot);
        const amt = item && item.amount > 1 ? prompt('Amount to drop:', '1') : 1;
        if (amt && parseInt(amt) > 0) {
            fetch('https://toastfm_core/dropItem', {
                method: 'POST', headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ slot: selectedSlot, amount: parseInt(amt) })
            });
        }
    },

    openGiveModal() {
        if (!selectedSlot) return;
        const item = items.find(it => it.slot === selectedSlot);
        if (!item) return;
        this.giveItemName.textContent = item.label || item.name;
        this.giveModal.classList.remove('hidden');

        fetch('https://toastfm_core/getPlayerList', {
            method: 'POST', headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({})
        }).then(r => r.json()).then(players => {
            this.playerList.innerHTML = players.length === 0
                ? '<p style="color:#475569;padding:10px 0;">No nearby players</p>'
                : players.map(p =>
                    `<button class="player-btn" data-id="${p.id}"><i class="fas fa-user"></i> ${p.name} (${p.id})</button>`
                ).join('');

            this.playerList.querySelectorAll('.player-btn').forEach(btn => {
                btn.onclick = () => {
                    const targetId = btn.dataset.id;
                    const amt = parseInt(this.giveAmount.value) || 1;
                    fetch('https://toastfm_core/giveItem', {
                        method: 'POST', headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify({ targetId: targetId, slot: selectedSlot, amount: amt })
                    });
                    this.closeGiveModal();
                };
            });
        });
    },

    closeGiveModal() {
        this.giveModal.classList.add('hidden');
        this.playerList.innerHTML = '';
    }
};

InvApp.init();
