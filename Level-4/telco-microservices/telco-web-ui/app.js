const API = window.location.port === '3000' ? '/api' : 'http://localhost:8080/api';

const VIEW_META = {
  dashboard: {
    title: 'Operations Dashboard',
    subtitle: 'Real-time billing platform health and KPIs',
  },
  subscribers: {
    title: 'Subscriber & Plan Master',
    subtitle: 'Customer accounts, rate plans, and service status',
  },
  pipeline: {
    title: 'Daily CDR Pipeline',
    subtitle: 'CDR ingestion, aggregation, rating, and bill generation',
  },
  bills: {
    title: 'Billing & Payments',
    subtitle: 'Open bills, CSR payment posting, and TELAPP2 settlement',
  },
  disputes: {
    title: 'Dispute Management',
    subtitle: 'Billing disputes and credit adjustments (TELAPP2)',
  },
  ops: {
    title: 'Platform Operations',
    subtitle: 'Environment checks, catalog scan, and month-end close',
  },
};

const STAT_META = [
  { key: 'unrated', label: 'Unrated CDRs', icon: '📡', hint: 'Pending rating' },
  { key: 'errors', label: 'CDR Errors', icon: '⚠️', hint: 'Rejected records' },
  { key: 'bills', label: 'Open Bills', icon: '📄', hint: 'Billing cycle' },
  { key: 'payments', label: 'Payments', icon: '💳', hint: 'Posted today' },
];

async function api(path, opts = {}) {
  const res = await fetch(`${API}${path}`, {
    headers: { 'Content-Type': 'application/json', ...(opts.headers || {}) },
    ...opts,
  });
  const text = await res.text();
  let data;
  try { data = text ? JSON.parse(text) : null; } catch { data = text; }
  if (!res.ok) throw new Error(typeof data === 'string' ? data : JSON.stringify(data));
  return data;
}

function statusBadge(code) {
  const c = (code || '').toLowerCase();
  const cls = ['ac', 'op', 'pt', 'pd', 'ds', 'wo'].includes(c) ? c : 'default';
  return `<span class="badge badge-${cls}">${code || '—'}</span>`;
}

function fmtMoney(n) {
  return `$${Number(n || 0).toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}`;
}

function showView(name) {
  document.querySelectorAll('.view').forEach(v => v.classList.remove('active'));
  document.querySelectorAll('.nav').forEach(n => n.classList.remove('active'));
  document.getElementById(`view-${name}`)?.classList.add('active');
  document.querySelector(`[data-view="${name}"]`)?.classList.add('active');
  const meta = VIEW_META[name] || { title: name, subtitle: '' };
  document.getElementById('view-title').textContent = meta.title;
  document.getElementById('view-subtitle').textContent = meta.subtitle;
}

document.querySelectorAll('.nav').forEach(btn => {
  btn.addEventListener('click', () => showView(btn.dataset.view));
});

function renderHealthGrid(h) {
  const grid = document.getElementById('health-grid');
  if (!h) {
    grid.innerHTML = '<p style="color:var(--muted);font-size:0.85rem">Unable to reach API gateway.</p>';
    return;
  }
  const services = [
    { id: 'gateway', label: 'Gateway', status: h.gateway === 'UP' ? 'UP' : h.status },
    { id: 'subscriber', label: 'Subscriber', status: h.subscriber?.status },
    { id: 'cdr', label: 'CDR', status: h.cdr?.status },
    { id: 'rating', label: 'Rating', status: h.rating?.status },
    { id: 'billing', label: 'Billing', status: h.billing?.status },
    { id: 'payment', label: 'Payment', status: h.payment?.status },
  ];
  grid.innerHTML = services.map(s => {
    const up = s.status === 'UP';
    return `<div class="health-chip">
      <span class="health-dot ${up ? 'up' : 'down'}"></span>
      <span class="svc-name">${s.label}</span>
    </div>`;
  }).join('');
}

async function loadHealth() {
  const pill = document.getElementById('health-pill');
  try {
    const h = await api('/health/platform');
    const checks = ['subscriber', 'cdr', 'rating', 'billing', 'payment'];
    const allUp = h.gateway === 'UP' && checks.every(k => h[k]?.status === 'UP');
    pill.textContent = allUp ? 'All services UP' : 'Degraded';
    pill.className = 'pill ' + (allUp ? 'ok' : 'bad');
    renderHealthGrid(h);
    document.getElementById('platform-health').textContent = JSON.stringify(h, null, 2);
    return h;
  } catch (e) {
    pill.textContent = 'Gateway offline';
    pill.className = 'pill bad';
    renderHealthGrid(null);
    document.getElementById('platform-health').textContent = String(e);
    return null;
  }
}

async function loadStats() {
  try {
    const [cdr, bills, pays] = await Promise.all([
      api('/cdr/stats'),
      api('/billing/bills').catch(() => []),
      api('/payments').catch(() => []),
    ]);
    const values = {
      unrated: cdr.unrated ?? 0,
      errors: cdr.errors ?? 0,
      bills: Array.isArray(bills) ? bills.length : 0,
      payments: Array.isArray(pays) ? pays.length : 0,
    };
    document.getElementById('stat-cards').innerHTML = STAT_META.map(s => `
      <div class="card">
        <div class="card-head">
          <div class="label">${s.label}</div>
          <div class="card-icon" aria-hidden="true">${s.icon}</div>
        </div>
        <div class="value">${values[s.key]}</div>
        <div class="hint">${s.hint}</div>
      </div>`).join('');
    document.getElementById('cdr-stats').textContent = JSON.stringify(cdr, null, 2);
  } catch (e) {
    console.error(e);
  }
}

async function loadSubscribers() {
  const [subs, plans] = await Promise.all([api('/subscribers'), api('/plans')]);
  document.querySelector('#tbl-subscribers tbody').innerHTML = subs.map(s => `<tr>
    <td class="mono">${s.msisdn}</td>
    <td>${s.firstName} ${s.lastName}</td>
    <td><span class="legacy-tag">${s.planCode}</span></td>
    <td>${statusBadge(s.statusCode)}</td>
    <td class="amount">${fmtMoney(s.currentBalance)}</td></tr>`).join('');
  document.querySelector('#tbl-plans tbody').innerHTML = plans.map(p => `<tr>
    <td class="mono">${p.planCode}</td>
    <td>${p.planDesc}</td>
    <td class="amount">${fmtMoney(p.monthlyFee)}</td>
    <td>${p.voiceInclMins} min</td>
    <td>${p.dataInclMb} MB</td></tr>`).join('');
}

async function loadBills() {
  const bills = await api('/billing/bills');
  const tb = document.querySelector('#tbl-bills tbody');
  tb.innerHTML = bills.length ? bills.map(b => `<tr>
    <td class="mono">${b.billId}</td>
    <td class="mono">${b.msisdn}</td>
    <td class="amount">${fmtMoney(b.totalAmount)}</td>
    <td class="amount">${fmtMoney(b.amountDue)}</td>
    <td class="amount">${fmtMoney(b.amountPaid || 0)}</td>
    <td>${statusBadge(b.statusCode)}</td>
    <td><button class="btn small secondary pay-row" data-id="${b.billId}" data-msisdn="${b.msisdn}" data-due="${b.amountDue}">Pay</button></td>
  </tr>`).join('') : '<tr><td colspan="7" style="color:var(--muted);text-align:center;padding:2rem">No bills — run the daily pipeline first.</td></tr>';
  document.querySelectorAll('.pay-row').forEach(btn => {
    btn.addEventListener('click', () => {
      const f = document.getElementById('pay-form');
      f.billId.value = btn.dataset.id;
      f.msisdn.value = btn.dataset.msisdn;
      f.amount.value = btn.dataset.due;
      showView('bills');
    });
  });
}

async function loadDisputes() {
  const rows = await api('/disputes');
  document.querySelector('#tbl-disputes tbody').innerHTML = rows.length ? rows.map(d => `<tr>
    <td class="mono">${d.id}</td>
    <td class="mono">${d.billId}</td>
    <td class="mono">${d.msisdn}</td>
    <td>${d.reason}</td>
    <td>${statusBadge(d.status)}</td></tr>`).join('')
    : '<tr><td colspan="5" style="color:var(--muted);text-align:center;padding:2rem">No disputes filed.</td></tr>';
}

document.getElementById('btn-pipeline').addEventListener('click', async () => {
  const el = document.getElementById('pipeline-result');
  const btn = document.getElementById('btn-pipeline');
  const label = btn.querySelector('.btn-label');
  el.classList.remove('hidden');
  btn.disabled = true;
  if (label) label.textContent = 'Running pipeline…';
  el.textContent = 'Executing TELDAY01 → TELRAT01 → TELBIL01…';
  try {
    const r = await api('/pipeline/daily', { method: 'POST' });
    el.textContent = JSON.stringify(r, null, 2);
    await refresh();
  } catch (e) {
    el.textContent = String(e);
  } finally {
    btn.disabled = false;
    if (label) label.textContent = 'Run Daily Pipeline';
  }
});

document.getElementById('btn-archive').addEventListener('click', async () => {
  try {
    const r = await api('/cdr/archive', { method: 'POST' });
    const msg = document.createElement('p');
    msg.className = 'msg ok';
    msg.textContent = `GDG archive complete — generation ${r.generation ?? 'updated'}`;
    document.getElementById('cdr-stats').before(msg);
    setTimeout(() => msg.remove(), 4000);
    loadStats();
  } catch (e) {
    alert(String(e));
  }
});

document.getElementById('pay-form').addEventListener('submit', async e => {
  e.preventDefault();
  const f = e.target;
  const msg = document.getElementById('pay-msg');
  try {
    await api('/payments', {
      method: 'POST',
      body: JSON.stringify({
        billId: f.billId.value,
        msisdn: f.msisdn.value || undefined,
        amount: Number(f.amount.value),
        method: f.method.value,
        reference: f.reference.value,
      }),
    });
    msg.textContent = 'Payment posted successfully — decoupled REST APIs (no cross-app VSAM coupling).';
    msg.className = 'msg ok';
    loadBills();
    loadStats();
  } catch (err) {
    msg.textContent = String(err);
    msg.className = 'msg err';
  }
});

document.getElementById('dispute-form').addEventListener('submit', async e => {
  e.preventDefault();
  const f = e.target;
  await api('/disputes', {
    method: 'POST',
    body: JSON.stringify({ billId: f.billId.value, msisdn: f.msisdn.value, reason: f.reason.value }),
  });
  f.reset();
  loadDisputes();
});

document.getElementById('btn-health').addEventListener('click', async () => {
  const h = await loadHealth();
  const el = document.getElementById('ops-health');
  el.classList.remove('empty-hint');
  el.textContent = JSON.stringify(h, null, 2);
});

document.getElementById('btn-monthend').addEventListener('click', async () => {
  const el = document.getElementById('monthend-result');
  const btn = document.getElementById('btn-monthend');
  el.classList.remove('hidden');
  btn.disabled = true;
  try {
    el.textContent = JSON.stringify(await api('/billing/month-end', { method: 'POST' }), null, 2);
  } catch (e) {
    el.textContent = String(e);
  } finally {
    btn.disabled = false;
  }
});

document.getElementById('btn-refresh').addEventListener('click', refresh);

async function refresh() {
  await loadHealth();
  await loadStats();
  await loadSubscribers().catch(() => {});
  await loadBills().catch(() => {});
  await loadDisputes().catch(() => {});
}

refresh();
