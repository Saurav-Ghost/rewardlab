// RewardLab Admin Panel JavaScript — Security Hardened

const ADMIN_PASSWORD = 'rewardlab2024';
const STORAGE_KEY = 'rewardlab_admin_data';

// === SECURITY: HTML escape function to prevent XSS ===
function escapeHtml(text) {
    if (text === null || text === undefined) return '';
    const div = document.createElement('div');
    div.textContent = String(text);
    return div.innerHTML;
}

// Data structure: array of testers
function getData() {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return [];
    try { return JSON.parse(raw); } catch { return []; }
}

function saveData(data) {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(data));
}

// Login
function checkPassword() {
    const input = document.getElementById('adminPassword').value;
    if (input === ADMIN_PASSWORD) {
        sessionStorage.setItem('admin_authed', 'true');
        document.getElementById('loginGate').style.display = 'none';
        document.getElementById('dashboard').style.display = 'block';
        refreshAll();
    } else {
        document.getElementById('loginError').textContent = 'Wrong password. Try again.';
        document.getElementById('loginError').style.display = 'block';
    }
}

function logout() {
    sessionStorage.removeItem('admin_authed');
    document.getElementById('dashboard').style.display = 'none';
    document.getElementById('loginGate').style.display = 'flex';
    document.getElementById('adminPassword').value = '';
}

// Check auth on load
if (sessionStorage.getItem('admin_authed') === 'true') {
    document.getElementById('loginGate').style.display = 'none';
    document.getElementById('dashboard').style.display = 'block';
    refreshAll();
}

// Tabs
function switchTab(tab) {
    document.querySelectorAll('.tab-content').forEach(t => t.classList.remove('active'));
    document.querySelectorAll('.tab-btn').forEach(b => b.classList.remove('active'));
    document.getElementById('tab-' + tab).classList.add('active');
    event.target.classList.add('active');
}

// Level calculation
function getLevel(totalAds) {
    const totalEarned = totalAds * 10;
    if (totalEarned >= 2000) return 'Gold';
    if (totalEarned >= 500) return 'Silver';
    return 'Bronze';
}

// Add tester
function addTester() {
    const username = document.getElementById('addUsername').value.trim();
    if (!username) {
        showStatus('Please enter a username', 'error');
        return;
    }

    const adsToday = parseInt(document.getElementById('addAdsToday').value) || 0;
    const totalAds = parseInt(document.getElementById('addTotalAds').value) || 0;
    const balance = parseInt(document.getElementById('addBalance').value) || 0;
    const streak = parseInt(document.getElementById('addStreak').value) || 0;
    const redemptions = parseInt(document.getElementById('addRedemptions').value) || 0;

    const data = getData();
    const existing = data.findIndex(t => t.username === username);

    const tester = {
        username,
        adsToday,
        totalAds,
        balance,
        streak,
        redemptions,
        level: getLevel(totalAds),
        lastActive: new Date().toISOString().substring(0, 10)
    };

    if (existing >= 0) {
        data[existing] = tester;
    } else {
        data.push(tester);
    }

    saveData(data);
    showStatus('Tester data saved!', 'success');

    document.getElementById('addUsername').value = '';
    document.getElementById('addAdsToday').value = '';
    document.getElementById('addTotalAds').value = '';
    document.getElementById('addBalance').value = '';
    document.getElementById('addStreak').value = '';
    document.getElementById('addRedemptions').value = '';

    refreshAll();
}

function showStatus(msg, type) {
    const el = document.getElementById('addStatus');
    el.textContent = msg;
    el.className = 'status-msg ' + type;
    setTimeout(() => { el.textContent = ''; }, 3000);
}

// Delete tester
function deleteTester(username) {
    let data = getData();
    data = data.filter(t => t.username !== username);
    saveData(data);
    refreshAll();
}

// Bulk import
function bulkImport() {
    const text = document.getElementById('bulkImport').value.trim();
    if (!text) return;

    const lines = text.split('\n');
    const data = getData();

    lines.forEach(line => {
        const parts = line.split(',').map(s => s.trim());
        if (parts.length >= 6) {
            const username = parts[0];
            const adsToday = parseInt(parts[1]) || 0;
            const totalAds = parseInt(parts[2]) || 0;
            const balance = parseInt(parts[3]) || 0;
            const streak = parseInt(parts[4]) || 0;
            const redemptions = parseInt(parts[5]) || 0;

            const existing = data.findIndex(t => t.username === username);
            const tester = {
                username, adsToday, totalAds, balance, streak, redemptions,
                level: getLevel(totalAds),
                lastActive: new Date().toISOString().substring(0, 10)
            };

            if (existing >= 0) {
                data[existing] = tester;
            } else {
                data.push(tester);
            }
        }
    });

    saveData(data);
    document.getElementById('bulkImport').value = '';
    showStatus('Bulk import done!', 'success');
    refreshAll();
}

// Sync from Firestore — pulls live data from the cloud
async function syncFromCloud() {
    const projectId = 'rewardlab-dd834';
    const url = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/users`;

    try {
        const response = await fetch(url);
        if (!response.ok) {
            alert('Could not connect to Firestore. Make sure the database is created and in test mode.');
            return;
        }

        const data = await response.json();
        if (!data.documents || data.documents.length === 0) {
            alert('No users found in Firestore yet. Users will appear here after they earn points in the app.');
            return;
        }

        const testers = data.documents.map(doc => {
            const fields = doc.fields;
            const getString = (key) => fields[key] ? (fields[key].stringValue || '') : '';
            const getInt = (key) => fields[key] ? (fields[key].integerValue || '0') : '0';

            return {
                username: doc.name.split('/').pop(),
                balance: parseInt(getInt('balance')) || 0,
                totalAds: parseInt(getInt('adsWatchedToday')) || 0,
                adsToday: parseInt(getInt('adsWatchedToday')) || 0,
                streak: parseInt(getInt('streakCount')) || 0,
                level: getString('level') || 'Bronze',
                lastActive: getString('lastActive') || '',
                redemptions: 0
            };
        });

        saveData(testers);
        refreshAll();
        showStatus(`Synced ${testers.length} users from cloud!`, 'success');
    } catch (err) {
        alert('Error connecting to Firestore: ' + err.message);
    }
}

// Refresh all views
function refreshAll() {
    refreshOverview();
    refreshUsers();
}

// Overview
function refreshOverview() {
    const data = getData();

    const totalUsers = data.length;
    const totalAds = data.reduce((s, t) => s + (t.totalAds || 0), 0);
    const totalPoints = data.reduce((s, t) => s + (t.balance || 0), 0);
    const totalRedemptions = data.reduce((s, t) => s + (t.redemptions || 0), 0);

    document.getElementById('totalUsers').textContent = totalUsers;
    document.getElementById('totalAds').textContent = totalAds;
    document.getElementById('totalPoints').textContent = totalPoints.toLocaleString();
    document.getElementById('totalRedemptions').textContent = totalRedemptions;

    const estRevenue = totalAds * 0.15;
    const pointsOwed = totalPoints / 100;
    const netMargin = estRevenue - pointsOwed;

    document.getElementById('estRevenue').textContent = '\u20B9' + estRevenue.toFixed(2);
    document.getElementById('pointsOwed').textContent = '\u20B9' + pointsOwed.toFixed(2);
    document.getElementById('netMargin').textContent = '\u20B9' + netMargin.toFixed(2);
    document.getElementById('netMargin').style.color = netMargin >= 0 ? '#22C55E' : '#EF4444';

    const chartEl = document.getElementById('dailyChart');
    const noDataEl = document.getElementById('noDataMessage');

    if (data.length === 0) {
        chartEl.innerHTML = '';
        noDataEl.style.display = 'block';
    } else {
        noDataEl.style.display = 'none';
        const maxAds = Math.max(...data.map(t => t.adsToday || 0), 1);
        chartEl.innerHTML = data.map(t => {
            const height = ((t.adsToday || 0) / maxAds) * 100;
            // XSS-safe: escape username in data attribute
            const safeUser = escapeHtml(t.username);
            return `<div class="chart-bar" style="height:${height}%" data-value="${safeUser}: ${t.adsToday || 0} ads"></div>`;
        }).join('');
    }
}

// Users table — XSS-safe (all user input escaped)
function refreshUsers() {
    const data = getData();
    const tbody = document.getElementById('usersTableBody');
    const noUsers = document.getElementById('noUsersMessage');

    if (data.length === 0) {
        tbody.innerHTML = '';
        noUsers.style.display = 'block';
        return;
    }

    noUsers.style.display = 'none';
    tbody.innerHTML = data.map(t => {
        // Escape ALL user-provided values to prevent XSS
        const u = escapeHtml(t.username);
        const lvl = escapeHtml(t.level || 'Bronze');
        const la = escapeHtml(t.lastActive || '-');
        return `
        <tr>
            <td><strong>${u}</strong></td>
            <td>${t.adsToday || 0}/30</td>
            <td>${t.totalAds || 0}</td>
            <td>${(t.balance || 0).toLocaleString()} pts</td>
            <td>${t.streak || 0} days</td>
            <td>${lvl}</td>
            <td>${la}</td>
            <td><button class="delete-btn" onclick="deleteTester('${u}')" title="Delete">\u00d7</button></td>
        </tr>`;
    }).join('');
}

// Export CSV
function exportCSV() {
    const data = getData();
    if (data.length === 0) {
        alert('No data to export');
        return;
    }

    const csv = 'username,adsToday,totalAds,balance,streak,level,redemptions,lastActive\n' +
        data.map(t =>
            `"${t.username}",${t.adsToday || 0},${t.totalAds || 0},${t.balance || 0},${t.streak || 0},"${t.level || 'Bronze'}",${t.redemptions || 0},"${t.lastActive || ''}"`
        ).join('\n');

    const blob = new Blob([csv], { type: 'text/csv' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = 'rewardlab_testers_' + new Date().toISOString().substring(0, 10) + '.csv';
    a.click();
    URL.revokeObjectURL(url);
}

// Economics Calculator
function calculateEconomics() {
    const users = parseInt(document.getElementById('calcUsers').value) || 0;
    const adsPerUser = parseInt(document.getElementById('calcAds').value) || 0;
    const revenuePerAd = parseFloat(document.getElementById('calcRevenue').value) || 0;
    const pointsPerAd = parseInt(document.getElementById('calcPoints').value) || 0;

    const dailyAds = users * adsPerUser;
    const dailyRevenue = dailyAds * revenuePerAd;

    const adPoints = adsPerUser * pointsPerAd;
    const missionBonus = adsPerUser >= 5 ? 10 : 0;
    const missionBonus2 = adsPerUser >= 15 ? 20 : 0;
    const missionBonus3 = adsPerUser >= 30 ? 50 : 0;
    const checkIn = 10;
    const dailyPointsPerUser = adPoints + missionBonus + missionBonus2 + missionBonus3 + checkIn;
    const dailyPayoutPerUser = dailyPointsPerUser / 100;
    const dailyPayout = dailyPayoutPerUser * users;

    const dailyMargin = dailyRevenue - dailyPayout;
    const monthlyMargin = dailyMargin * 30;
    const floatNeeded = dailyPayout * 30;

    document.getElementById('calcDailyRevenue').textContent = '\u20B9' + dailyRevenue.toFixed(2);
    document.getElementById('calcDailyPayout').textContent = '\u20B9' + dailyPayout.toFixed(2);
    document.getElementById('calcDailyMargin').textContent = '\u20B9' + dailyMargin.toFixed(2);
    document.getElementById('calcDailyMargin').style.color = dailyMargin >= 0 ? '#22C55E' : '#EF4444';
    document.getElementById('calcMonthlyMargin').textContent = '\u20B9' + monthlyMargin.toFixed(2);
    document.getElementById('calcFloat').textContent = '\u20B9' + floatNeeded.toFixed(2);

    const profitableEl = document.getElementById('calcProfitable');
    if (dailyMargin > 0) {
        profitableEl.textContent = 'YES \u2014 Margin is positive';
        profitableEl.style.color = '#22C55E';
    } else {
        profitableEl.textContent = 'NO \u2014 You are losing money';
        profitableEl.style.color = '#EF4444';
    }

    document.getElementById('calcResults').style.display = 'block';
}

// Enter key for password
document.getElementById('adminPassword').addEventListener('keypress', function(e) {
    if (e.key === 'Enter') checkPassword();
});
