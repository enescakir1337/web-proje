const adminInfo = document.getElementById('adminInfo');
const logoutBtn = document.getElementById('logoutBtn');
const usersList = document.getElementById('usersList');
const logsList = document.getElementById('logsList');
const logActionFilter = document.getElementById('logActionFilter');
const logUserFilter = document.getElementById('logUserFilter');
const refreshLogsBtn = document.getElementById('refreshLogsBtn');
const logCountLabel = document.getElementById('logCountLabel');
const heroSettingsForm = document.getElementById('heroSettingsForm');
const inputHeroLine1 = document.getElementById('inputHeroLine1');
const inputHeroLine2 = document.getElementById('inputHeroLine2');
const inputHeroHighlight = document.getElementById('inputHeroHighlight');
const previewHeroLine1 = document.getElementById('previewHeroLine1');
const previewHeroLine2 = document.getElementById('previewHeroLine2');
const previewHeroHighlight = document.getElementById('previewHeroHighlight');
const resetHeroBtn = document.getElementById('resetHeroBtn');
const statUsers = document.getElementById('statUsers');
const statVehicles = document.getElementById('statVehicles');
const statActiveQr = document.getElementById('statActiveQr');
const statScans = document.getElementById('statScans');

const user = JSON.parse(localStorage.getItem('user') || 'null');

if (!user || !user.id) {
  alert('Lütfen önce giriş yapın.');
  window.location.replace('index.html');
}

const currentRole = user.role || 'user';
if (currentRole !== 'admin' && currentRole !== 'root') {
  alert('Bu sayfaya erişim yetkiniz yok.');
  window.location.replace('dashboard.html');
}

let activeAdminRole = currentRole;

const LOG_ACTION_LABELS = {
  register: 'Kayıt Olma',
  login: 'Giriş Yapma',
  purchase: 'Satın Alma',
  qr_create: 'QR Oluşturma',
  vehicle_add: 'Araç Ekleme'
};

function escapeHtml(value) {
  const replacements = {
    '&' : '\u0026amp;',
    '<' : '\u0026lt;',
    '>' : '\u0026gt;',
    '"' : '\u0026quot;',
    "'" : '\u0026#39;'
  };
  return String(value ?? '').replace(/[&<>"']/g, (ch) => replacements[ch]);
}

function handleUnauthorized() {
  alert('Oturumunuz sona erdi. Lütfen tekrar giriş yapın.');
  localStorage.removeItem('user');
  window.location.href = 'index.html';
}

function formatLogDate(raw) {
  if (!raw) return '-';
  const normalized = String(raw).includes('T') ? String(raw) : String(raw).replace(' ', 'T') + 'Z';
  const parsed = new Date(normalized);
  if (Number.isNaN(parsed.getTime())) {
    return String(raw);
  }
  return parsed.toLocaleString('tr-TR', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit'
  });
}

if (adminInfo) {
  adminInfo.textContent = user.fullName || user.email || '';
}

if (logoutBtn) {
  logoutBtn.onclick = async () => {
    try {
      await fetch('/api/auth/logout', { method: 'POST' });
    } catch (e) {
      console.warn('Oturum kapatma isteği gönderilemedi.', e);
    }
    localStorage.removeItem('user');
    window.location.href = 'index.html';
  };
}

function switchAdminSection(sectionName) {
  document.querySelectorAll('.panel-menu button[data-section]').forEach((btn) => {
    btn.classList.toggle('active', btn.getAttribute('data-section') === sectionName);
  });
  document.querySelectorAll('.panel-section').forEach((sec) => {
    sec.classList.toggle('active', sec.id === 'section-' + sectionName);
  });
  if (sectionName === 'logs') {
    loadLogs();
  } else if (sectionName === 'site-content') {
    loadHeroSettings();
  }
}

document.querySelectorAll('.panel-menu button[data-section]').forEach((btn) => {
  btn.addEventListener('click', () => {
    switchAdminSection(btn.getAttribute('data-section'));
  });
});

function setStats(stats) {
  if (statUsers) statUsers.textContent = stats.userCount ?? '-';
  if (statVehicles) statVehicles.textContent = stats.vehicleCount ?? '-';
  if (statActiveQr) statActiveQr.textContent = stats.activeQrCount ?? '-';
  if (statScans) statScans.textContent = stats.totalScans ?? '-';
  const countLabel = document.getElementById('userCountLabel');
  if (countLabel && stats.userCount !== undefined) countLabel.textContent = stats.userCount;
}

function updateRoleBanner(role) {
  const badge = document.getElementById('adminRoleBadge');
  const notice = document.getElementById('adminRoleNotice');

  if (badge) {
    badge.style.display = 'inline-block';
    if (role === 'root') {
      badge.textContent = 'Üst Yönetici (Root)';
      badge.style.background = 'rgba(223, 177, 95, 0.2)';
      badge.style.color = '#dfb15f';
      badge.style.border = '1px solid rgba(223, 177, 95, 0.4)';
    } else {
      badge.textContent = 'Sistem Yöneticisi (Admin)';
      badge.style.background = 'rgba(59, 130, 246, 0.15)';
      badge.style.color = '#93c5fd';
      badge.style.border = '1px solid rgba(59, 130, 246, 0.3)';
    }
  }

  if (notice) {
    if (role === 'root') {
      notice.style.display = 'none';
    } else {
      notice.style.display = 'block';
      notice.textContent = 'Bilgilendirme: "Sistem Yöneticisi" yetkisiyle oturum açtınız. Kullanıcıların üyelik planlarını güncelleyebilir ve işlem loglarını inceleyebilirsiniz. Rol atama ve kullanıcı silme yetkisi yalnızca "Üst Yönetici (Root)" rolüne aittir.';
    }
  }
}

function populateLogUserFilter(users) {
  if (!logUserFilter) return;
  const previous = logUserFilter.value || '0';
  let html = '<option value="0">Tüm Kullanıcılar</option>';
  users.forEach((u) => {
    const uid = Number(u.id);
    const label = `${u.full_name || 'İsimsiz'} (${u.email || '-'})`;
    html += `<option value="${uid}">${escapeHtml(label)}</option>`;
  });
  logUserFilter.innerHTML = html;
  if ([...logUserFilter.options].some((o) => o.value === previous)) {
    logUserFilter.value = previous;
  }
}

function buildUserRow(u) {
  const uid = Number(u.id);
  const self = uid === Number(user.id);
  const role = u.role || 'user';
  const plan = u.plan_tier || 'free';
  const isRoot = activeAdminRole === 'root';

  // Root rolü atanamaz; yeni yöneticiler yalnızca "admin" olarak oluşturulur.
  const roleOptions = ['user', 'admin']
    .map(r => `<option value="${r}" ${r === role ? 'selected' : ''}>${r}</option>`)
    .join('');
  const planOptions = ['free', 'pro', 'business']
    .map(p => `<option value="${p}" ${p === plan ? 'selected' : ''}>${p}</option>`)
    .join('');

  const lockedRoot = !isRoot && role === 'root';

  let roleCell = '';
  if (self || lockedRoot) {
    roleCell = `<strong>${escapeHtml(role)}</strong>`;
  } else if (isRoot) {
    roleCell = `<select data-field="role" data-user="${uid}">${roleOptions}</select>`;
  } else {
    roleCell = `<span style="color:var(--muted);">${escapeHtml(role)}</span>
                <input type="hidden" data-field="role" data-user="${uid}" value="${escapeHtml(role)}">`;
  }

  const planCell = (self || lockedRoot)
    ? `<span>${escapeHtml(plan)}</span>`
    : `<select data-field="plan" data-user="${uid}">${planOptions}</select>`;

  let actions = '';
  if (self) {
    actions = '<span style="color: var(--muted); font-size: 0.82rem;">(Siz)</span>';
  } else if (lockedRoot) {
    actions = '<span style="color: var(--muted); font-size: 0.82rem;">(Üst Yönetici)</span>';
  } else if (isRoot) {
    actions = `<div class="row-actions">
        <button class="btn btn-primary btn-sm" data-action="update" data-user="${uid}">Kaydet</button>
        <button class="btn btn-outline btn-sm" data-action="delete" data-user="${uid}">Sil</button>
      </div>`;
  } else {
    actions = `<div class="row-actions">
        <button class="btn btn-primary btn-sm" data-action="update" data-user="${uid}">Planı Kaydet</button>
        <button class="btn btn-outline btn-sm" disabled style="opacity: 0.35; cursor: not-allowed;" title="Sadece Root Admin silebilir">Sil</button>
      </div>`;
  }

  return `<tr>
    <td>${uid}</td>
    <td>${escapeHtml(u.full_name || '-')}</td>
    <td>${escapeHtml(u.email || '-')}</td>
    <td>${roleCell}</td>
    <td>${planCell}</td>
    <td>${actions}</td>
  </tr>`;
}

async function loadUsers() {
  try {
    const res = await fetch('/api/admin/users');
    if (res.status === 401) {
      handleUnauthorized();
      return;
    }
    if (res.status === 403) {
      alert('Bu sayfaya erişim yetkiniz yok.');
      window.location.replace('dashboard.html');
      return;
    }
    const data = await res.json();
    if (data.success && usersList) {
      if (data.current_user_role) {
        activeAdminRole = data.current_user_role;
      }
      updateRoleBanner(activeAdminRole);
      setStats(data.stats || {});
      const users = data.users || [];
      populateLogUserFilter(users);
      if (users.length === 0) {
        usersList.innerHTML = '<p style="padding: 12px 14px; color: var(--muted);">Kullanıcı bulunamadı.</p>';
        return;
      }
      let html = `<table class="data-table">
        <thead><tr>
          <th>ID</th>
          <th>Ad Soyad</th>
          <th>E-posta</th>
          <th>Rol</th>
          <th>Plan</th>
          <th>İşlemler</th>
        </tr></thead><tbody>`;
      users.forEach(u => {
        html += buildUserRow(u);
      });
      html += '</tbody></table>';
      usersList.innerHTML = html;
    }
  } catch (e) {
    if (usersList) usersList.innerHTML = '<p style="padding: 12px 14px; color: var(--muted);">Sunucuya ulaşılamadı.</p>';
  }
}

function buildLogRow(log) {
  const actionType = String(log.action_type || '');
  const actionLabel = LOG_ACTION_LABELS[actionType] || actionType || '-';
  const badgeClass = LOG_ACTION_LABELS[actionType] ? `log-badge log-badge--${actionType}` : 'log-badge';

  return `<tr>
    <td style="white-space: nowrap; color: var(--muted); font-size: 0.82rem;">${escapeHtml(formatLogDate(log.created_at))}</td>
    <td>
      <strong>${escapeHtml(log.user_name || '-')}</strong>
      <span class="log-user-sub">${escapeHtml(log.user_email || '-')}</span>
    </td>
    <td><span class="${badgeClass}">${escapeHtml(actionLabel)}</span></td>
    <td>${escapeHtml(log.description || '-')}</td>
    <td style="white-space: nowrap; color: var(--muted); font-size: 0.82rem;">${escapeHtml(log.ip_address || '-')}</td>
  </tr>`;
}

async function loadLogs() {
  if (!logsList) return;
  logsList.innerHTML = '<p style="padding: 12px 14px; color: var(--muted);">Yükleniyor...</p>';

  const params = new URLSearchParams();
  const actionVal = logActionFilter ? logActionFilter.value : '';
  const userVal = logUserFilter ? logUserFilter.value : '0';
  if (actionVal) params.set('action_type', actionVal);
  if (userVal && userVal !== '0') params.set('user_id', userVal);

  const query = params.toString();
  const url = query ? `/api/admin/logs?${query}` : '/api/admin/logs';

  try {
    const res = await fetch(url);
    if (res.status === 401) {
      handleUnauthorized();
      return;
    }
    if (res.status === 403) {
      alert('Bu sayfaya erişim yetkiniz yok.');
      window.location.replace('dashboard.html');
      return;
    }
    const data = await res.json();
    if (!data.success) {
      logsList.innerHTML = `<p style="padding: 12px 14px; color: var(--muted);">${escapeHtml(data.message || 'Loglar alınamadı.')}</p>`;
      return;
    }

    const logs = data.logs || [];
    if (logCountLabel) logCountLabel.textContent = String(logs.length);

    if (logs.length === 0) {
      logsList.innerHTML = '<p style="padding: 12px 14px; color: var(--muted);">Seçili filtrelere uygun log kaydı bulunamadı.</p>';
      return;
    }

    let html = `<table class="data-table">
      <thead><tr>
        <th>Tarih</th>
        <th>Kullanıcı</th>
        <th>İşlem</th>
        <th>Açıklama</th>
        <th>IP</th>
      </tr></thead><tbody>`;
    logs.forEach((log) => {
      html += buildLogRow(log);
    });
    html += '</tbody></table>';
    logsList.innerHTML = html;
  } catch (e) {
    logsList.innerHTML = '<p style="padding: 12px 14px; color: var(--muted);">Sunucuya ulaşılamadı.</p>';
  }
}

if (logActionFilter) {
  logActionFilter.addEventListener('change', loadLogs);
}
if (logUserFilter) {
  logUserFilter.addEventListener('change', loadLogs);
}
if (refreshLogsBtn) {
  refreshLogsBtn.addEventListener('click', loadLogs);
}

let heroDefaults = {
  hero_line1: 'Hatalı parkta',
  hero_line2: 'anında iletişim.',
  hero_highlight: "QR'ı okut, araç sahibine hemen ulaş"
};

function updateHeroPreview() {
  if (previewHeroLine1 && inputHeroLine1) {
    previewHeroLine1.textContent = inputHeroLine1.value || heroDefaults.hero_line1;
  }
  if (previewHeroLine2 && inputHeroLine2) {
    previewHeroLine2.textContent = inputHeroLine2.value || heroDefaults.hero_line2;
  }
  if (previewHeroHighlight && inputHeroHighlight) {
    previewHeroHighlight.textContent = inputHeroHighlight.value || heroDefaults.hero_highlight;
  }
}

async function loadHeroSettings() {
  if (!inputHeroLine1 || !inputHeroLine2 || !inputHeroHighlight) return;
  try {
    const res = await fetch('/api/site-settings');
    const data = await res.json();
    if (!data.success || !data.settings) return;
    if (data.defaults) {
      heroDefaults = data.defaults;
    }
    inputHeroLine1.value = data.settings.hero_line1 || heroDefaults.hero_line1;
    inputHeroLine2.value = data.settings.hero_line2 || heroDefaults.hero_line2;
    inputHeroHighlight.value = data.settings.hero_highlight || heroDefaults.hero_highlight;
    updateHeroPreview();
  } catch (e) {
    console.warn('Ana sayfa ayarları yüklenemedi.', e);
  }
}

[inputHeroLine1, inputHeroLine2, inputHeroHighlight].forEach((input) => {
  if (input) {
    input.addEventListener('input', updateHeroPreview);
  }
});

if (resetHeroBtn) {
  resetHeroBtn.addEventListener('click', () => {
    if (inputHeroLine1) inputHeroLine1.value = heroDefaults.hero_line1;
    if (inputHeroLine2) inputHeroLine2.value = heroDefaults.hero_line2;
    if (inputHeroHighlight) inputHeroHighlight.value = heroDefaults.hero_highlight;
    updateHeroPreview();
  });
}

if (heroSettingsForm) {
  heroSettingsForm.addEventListener('submit', async (e) => {
    e.preventDefault();
    const payload = {
      hero_line1: inputHeroLine1 ? inputHeroLine1.value.trim() : '',
      hero_line2: inputHeroLine2 ? inputHeroLine2.value.trim() : '',
      hero_highlight: inputHeroHighlight ? inputHeroHighlight.value.trim() : ''
    };
    try {
      const res = await fetch('/api/site-settings', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload)
      });
      if (res.status === 401) {
        handleUnauthorized();
        return;
      }
      const result = await res.json();
      if (result.success) {
        alert(result.message || 'Duyuru yazısı güncellendi.');
        updateHeroPreview();
      } else {
        alert('Hata: ' + (result.message || 'Kaydedilemedi.'));
      }
    } catch (err) {
      alert('Sunucuya ulaşılamadı.');
    }
  });
}

usersList.addEventListener('click', async (e) => {
  const btn = e.target.closest('button[data-action]');
  if (!btn) return;
  const uid = Number(btn.getAttribute('data-user'));
  const action = btn.getAttribute('data-action');

  if (action === 'delete') {
    if (!confirm('Bu kullanıcı ve ona bağlı TÜM veriler (araç, QR, satın alma) silinecek. Onaylıyor musunuz?')) {
      return;
    }
    try {
      const res = await fetch('/api/admin/users', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ action: 'delete', user_id: uid })
      });
      const result = await res.json();
      if (result.success) {
        alert(result.message);
        loadUsers();
      } else {
        alert('Hata: ' + result.message);
      }
    } catch (err) {
      alert('Sunucuya ulaşılamadı.');
    }
  } else if (action === 'update') {
    const roleSel = usersList.querySelector(`[data-field="role"][data-user="${uid}"]`);
    const planSel = usersList.querySelector(`select[data-field="plan"][data-user="${uid}"]`);
    try {
      const res = await fetch('/api/admin/users', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          action: 'update',
          user_id: uid,
          role: roleSel ? roleSel.value : undefined,
          plan_tier: planSel ? planSel.value : undefined
        })
      });
      const result = await res.json();
      if (result.success) {
        alert(result.message);
        loadUsers();
      } else {
        alert('Hata: ' + result.message);
      }
    } catch (err) {
      alert('Sunucuya ulaşılamadı.');
    }
  }
});

loadUsers();
loadHeroSettings();
