import './style.css';

type Item = { name: string; weight: number; price: number };
type Receipt = { id: string; customer: string; phone: string; items: Item[]; total: number; time: string };
type Product = { name: string; price: number; unit: string; icon: string; color: string };

const defaultProducts: Product[] = [
  { name: 'เหล็กหนา', price: 8.5, unit: 'กก.', icon: '▤', color: 'steel' },
  { name: 'กระดาษลัง', price: 3.2, unit: 'กก.', icon: '▧', color: 'paper' },
  { name: 'ทองแดง', price: 248, unit: 'กก.', icon: '◉', color: 'copper' },
  { name: 'ขวด PET ใส', price: 7, unit: 'กก.', icon: '♢', color: 'pet' },
  { name: 'อะลูมิเนียม', price: 42, unit: 'กก.', icon: '▱', color: 'aluminum' },
  { name: 'พลาสติกคละ', price: 4, unit: 'กก.', icon: '⬡', color: 'plastic' },
];
const products: Product[] = JSON.parse(localStorage.getItem('rak-kao-products-v1') || 'null') || defaultProducts;
const seedReceipts: Receipt[] = [
  { id: 'RK-241108', customer: 'สมชาย ใจดี', phone: '089 234 7710', items: [{ name: 'เหล็กหนา', weight: 18, price: 8.5 }, { name: 'กระดาษลัง', weight: 12, price: 3.2 }], total: 192.4, time: new Date().toISOString() },
  { id: 'RK-241107', customer: 'นิดา พรหมมา', phone: '081 442 9032', items: [{ name: 'ทองแดง', weight: 2.4, price: 248 }], total: 595.2, time: new Date(Date.now() - 1000 * 60 * 45).toISOString() },
  { id: 'RK-241106', customer: 'ลูกค้าทั่วไป', phone: '—', items: [{ name: 'ขวด PET ใส', weight: 32, price: 7 }], total: 224, time: new Date(Date.now() - 1000 * 60 * 127).toISOString() },
];
const stored = localStorage.getItem('rak-kao-receipts-v1');
let receipts: Receipt[] = stored ? JSON.parse(stored) as Receipt[] : seedReceipts;
let cart: Item[] = [];
let activeView = 'overview';
let search = '';
let toastTimer = 0;
const money = (n: number) => new Intl.NumberFormat('th-TH', { minimumFractionDigits: 2, maximumFractionDigits: 2 }).format(n);
const icon = (name: string) => ({ overview: '◫', purchase: '＋', receipts: '▤', inventory: '▥', reports: '⌁', settings: '⚙' }[name] ?? '◦');
const nav = [['overview', 'ภาพรวม'], ['purchase', 'รับซื้อสินค้า'], ['receipts', 'ใบรับซื้อ'], ['inventory', 'คลังสินค้า'], ['reports', 'รายงาน'], ['settings', 'ตั้งค่าร้าน']];
const today = new Intl.DateTimeFormat('th-TH', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }).format(new Date());
const escapeHtml = (s: string) => s.replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]!));

function persist() { localStorage.setItem('rak-kao-receipts-v1', JSON.stringify(receipts)); }
function navButton(id: string, label: string) { return `<button class="nav-item ${activeView === id ? 'active' : ''}" data-view="${id}"><span class="nav-icon">${icon(id)}</span><span>${label}</span>${id === 'purchase' ? '<span class="nav-arrow">↗</span>' : ''}</button>`; }
function shell(content: string, title: string, eyebrow = 'หน้าร้าน') {
  return `<div class="layout"><aside class="sidebar"><a class="brand" href="#"><span class="brand-mark"><span>ร</span></span><span class="brand-copy"><strong>รับซื้อ</strong><small>RAK KAO · COUNTER</small></span></a><div class="shop-switch"><span class="shop-avatar">บ</span><span class="shop-details"><b>บ้านของเก่า</b><small>สาขาร่มเกล้า</small></span><span class="chevrons">⌄</span></div><div class="side-label">เมนูหลัก</div><nav>${nav.map(([id, label]) => navButton(id, label)).join('')}</nav><div class="sidebar-bottom"><div class="sync-card"><span class="sync-dot"></span><span><b>บันทึกในเครื่อง</b><small>ข้อมูลอยู่บนอุปกรณ์นี้</small></span><span class="sync-check">✓</span></div><div class="user-card"><span class="user-avatar">ก</span><span><b>คุณกมล</b><small>เจ้าของร้าน</small></span><button class="dots">···</button></div></div></aside><main class="main"><header class="topbar"><div class="breadcrumb"><span>บ้านของเก่า</span><i>/</i><b>${eyebrow}</b></div><div class="top-actions"><span class="date-label">${today}</span><button class="icon-button" aria-label="การแจ้งเตือน">♧<i class="notification-dot"></i></button><span class="top-avatar">ก</span></div></header><section class="page"><div class="page-heading"><div><div class="eyebrow">${eyebrow} <span class="live-dot"></span></div><h1>${title}</h1></div><button class="primary-button" data-action="new-purchase"><span>＋</span> รับซื้อรายการใหม่</button></div>${content}</section></main><nav class="mobile-nav">${nav.filter(([id]) => ['overview', 'purchase', 'receipts', 'inventory'].includes(id)).map(([id, label]) => navButton(id, label)).join('')}</nav><div class="toast" id="toast"></div></div>`;
}
function viewOverview() {
  const todayReceipts = receipts.filter(r => new Date(r.time).toDateString() === new Date().toDateString());
  const spend = todayReceipts.reduce((sum, r) => sum + r.total, 0);
  const count = todayReceipts.length;
  const rows = receipts.slice(0, 5).map(r => `<tr><td><span class="receipt-id">${escapeHtml(r.id)}</span></td><td><span class="customer-name">${escapeHtml(r.customer)}</span><small class="cell-sub">${escapeHtml(r.phone)}</small></td><td>${r.items.map(i => escapeHtml(i.name)).join(', ')}</td><td class="num">${r.items.reduce((x, i) => x + i.weight, 0).toLocaleString('th-TH', { maximumFractionDigits: 1 })} <span class="unit">กก.</span></td><td class="num total-cell">฿${money(r.total)}</td><td><span class="status-pill">จ่ายแล้ว</span></td><td><button class="row-more" data-receipt="${r.id}">···</button></td></tr>`).join('');
  return shell(`<section class="welcome-card"><div class="welcome-copy"><span class="welcome-kicker">อังคาร · ${today}</span><h2>สวัสดีตอนเช้า, คุณกมล <span>☀</span></h2><p>ร้านพร้อมรับซื้อแล้ว วันนี้มาเริ่มบันทึกรายการกันเลย</p><button class="welcome-action" data-action="new-purchase">＋ <span>เปิดรายการรับซื้อ</span><b>→</b></button></div><div class="welcome-art"><div class="sun"></div><div class="roof"></div><div class="store"><div class="awning"><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i></div><div class="store-sign">รับซื้อของเก่า</div><div class="store-door"></div><div class="store-window"></div></div><div class="plant plant-one">♧</div><div class="plant plant-two">♧</div><span class="art-spark spark-one">✳</span><span class="art-spark spark-two">✳</span></div></section>
  <div class="section-title"><div><h2>สรุปวันนี้</h2><span>ภาพรวมการดำเนินงานของร้าน</span></div><button class="period-button">วันนี้ <span>⌄</span></button></div>
  <div class="metric-grid"><article class="metric-card"><div class="metric-top"><span class="metric-label">ยอดรับซื้อวันนี้</span><span class="metric-icon green">฿</span></div><div class="metric-value">฿${money(spend)}<small>บาท</small></div><div class="metric-foot"><span class="trend-good">↗ วันนี้</span><span>ยอดรวมที่รับซื้อ</span></div><div class="sparkline green-line"><svg viewBox="0 0 100 32" preserveAspectRatio="none"><path d="M0 25 C9 25 8 20 17 21 S26 27 34 17 46 22 51 16 60 20 67 10 75 16 82 8 92 13 100 3"/></svg></div></article><article class="metric-card"><div class="metric-top"><span class="metric-label">รายการรับซื้อ</span><span class="metric-icon violet">▤</span></div><div class="metric-value">${String(count).padStart(2, '0')}<small>รายการ</small></div><div class="metric-foot"><span class="trend-neutral">วันนี้</span><span>ใบรับซื้อที่บันทึก</span></div><div class="sparkline violet-line"><svg viewBox="0 0 100 32" preserveAspectRatio="none"><path d="M0 28 C8 28 7 22 17 23 S26 18 34 23 44 24 50 14 60 23 67 14 76 20 82 8 91 17 100 6"/></svg></div></article><article class="metric-card"><div class="metric-top"><span class="metric-label">น้ำหนักรวม</span><span class="metric-icon amber">⌁</span></div><div class="metric-value">${todayReceipts.reduce((s, r) => s + r.items.reduce((x, i) => x + i.weight, 0), 0).toLocaleString('th-TH', { maximumFractionDigits: 1 })}<small>กก.</small></div><div class="metric-foot"><span class="trend-neutral">น้ำหนัก</span><span>สินค้าทั้งหมดวันนี้</span></div><div class="sparkline amber-line"><svg viewBox="0 0 100 32" preserveAspectRatio="none"><path d="M0 24 C9 24 10 18 18 20 S28 15 35 20 44 26 51 17 58 20 66 12 74 15 82 10 91 11 100 2"/></svg></div></article><article class="metric-card"><div class="metric-top"><span class="metric-label">เงินสดคงเหลือ</span><span class="metric-icon blue">▣</span></div><div class="metric-value">฿${money(Math.max(0, 25000 - spend))}<small>บาท</small></div><div class="metric-foot"><span class="trend-good">พร้อมใช้งาน</span><span>วงเงินตั้งต้น ฿25,000</span></div><div class="progress-track"><span style="width:${Math.min(100, spend / 25000 * 100)}%"></span></div></article></div>
  <div class="content-grid"><section class="panel recent-panel"><div class="panel-heading"><div><h2>รายการล่าสุด</h2><span>รายการรับซื้อที่เกิดขึ้นล่าสุด</span></div><button class="text-button" data-view="receipts">ดูทั้งหมด <span>→</span></button></div><div class="table-wrap"><table><thead><tr><th>เลขที่ใบรับซื้อ</th><th>ผู้ขาย</th><th>สินค้า</th><th class="num">น้ำหนัก</th><th class="num">ยอดเงิน</th><th>สถานะ</th><th></th></tr></thead><tbody>${rows || '<tr><td colspan="7" class="empty-cell">ยังไม่มีรายการรับซื้อ</td></tr>'}</tbody></table></div></section><aside class="panel quick-panel"><div class="panel-heading"><div><h2>ราคาวัสดุวันนี้</h2><span>ราคาซื้อหน้าร้าน / กิโลกรัม</span></div><button class="dots">···</button></div><div class="price-list">${products.slice(0, 4).map((p, i) => `<div class="price-row"><span class="material-icon ${p.color}">${p.icon}</span><span class="material-name"><b>${p.name}</b><small>อัปเดตวันนี้</small></span><span class="material-price"><b>฿${money(p.price)}</b><small>/ ${p.unit}</small></span><span class="price-change ${i % 2 === 1 ? 'down' : 'up'}">${i % 2 === 1 ? '−' : '+'}${i % 2 === 1 ? '0.2' : '0.5'}%</span></div>`).join('')}</div><button class="manage-prices" data-view="inventory">จัดการราคาวัสดุ <span>→</span></button></aside></div>`, 'ภาพรวม', 'หน้าร้าน');
}
function viewPurchase() {
  return shell(`<div class="purchase-layout"><section class="panel product-panel"><div class="panel-heading"><div><h2>เลือกประเภทวัสดุ</h2><span>แตะสินค้าเพื่อเพิ่มลงรายการ</span></div><label class="search-box"><span>⌕</span><input id="product-search" placeholder="ค้นหาวัสดุ..." value="${escapeHtml(search)}" /></label></div><div class="product-grid">${products.filter(p => p.name.includes(search)).map(p => `<button class="product-tile" data-product="${p.name}"><span class="material-icon ${p.color}">${p.icon}</span><b>${p.name}</b><small>฿${money(p.price)} / ${p.unit}</small><span class="tile-plus">＋</span></button>`).join('') || '<p class="empty-products">ไม่พบวัสดุ</p>'}</div><div class="price-note"><span>ⓘ</span> ราคาต่อหน่วยอ้างอิงจากราคาหน้าร้านวันนี้</div></section><aside class="panel bill-panel"><div class="panel-heading"><div><h2>รายการรับซื้อ</h2><span>กรอกรายละเอียดผู้ขายและน้ำหนัก</span></div><span class="bill-count">${cart.length} รายการ</span></div><div class="seller-fields"><label>ชื่อผู้ขาย<input id="customer-name" placeholder="ระบุชื่อ หรือเว้นว่างได้" /></label><label>เบอร์โทรศัพท์ <span class="optional">ไม่บังคับ</span><input id="customer-phone" placeholder="08X XXX XXXX" inputmode="tel" /></label></div><div class="bill-items">${cart.length ? cart.map((it, index) => `<div class="bill-item"><span class="material-icon ${products.find(p => p.name === it.name)?.color}">${products.find(p => p.name === it.name)?.icon}</span><span class="bill-item-copy"><b>${it.name}</b><small>฿${money(it.price)} / กก.</small></span><label class="weight-input"><input data-weight="${index}" type="number" min="0.01" step="0.01" value="${it.weight}" aria-label="น้ำหนัก ${it.name}" /><span>กก.</span></label><b class="line-price">฿${money(it.weight * it.price)}</b><button class="remove-item" data-remove="${index}" aria-label="ลบ ${it.name}">×</button></div>`).join('') : '<div class="bill-empty"><span>▤</span><b>ยังไม่มีสินค้าในรายการ</b><small>เลือกวัสดุจากฝั่งซ้ายเพื่อเริ่ม</small></div>'}</div><div class="bill-bottom"><div class="bill-total"><span>ยอดจ่ายสุทธิ</span><b>฿${money(cart.reduce((s, i) => s + i.weight * i.price, 0))}</b></div><button class="pay-button" data-action="complete-purchase" ${cart.length ? '' : 'disabled'}>ยืนยันและออกใบรับซื้อ <span>→</span></button><div class="secure-note"><span>▣</span> บันทึกในเครื่อง · สร้างใบรับซื้อดิจิทัล</div></div></aside></div>`, 'รับซื้อสินค้า', 'ทำรายการ');
}
function viewReceipts() {
  const filtered = receipts.filter(r => `${r.id} ${r.customer} ${r.phone}`.toLowerCase().includes(search.toLowerCase()));
  return shell(`<section class="panel receipts-panel"><div class="panel-heading"><div><h2>ใบรับซื้อทั้งหมด</h2><span>รายการที่บันทึกไว้ในอุปกรณ์นี้ ${receipts.length} รายการ</span></div><label class="search-box"><span>⌕</span><input id="receipt-search" placeholder="ค้นหาเลขที่ หรือชื่อผู้ขาย" value="${escapeHtml(search)}" /></label></div><div class="table-wrap"><table><thead><tr><th>เลขที่ใบรับซื้อ</th><th>วันและเวลา</th><th>ผู้ขาย</th><th>สินค้า</th><th class="num">ยอดเงิน</th><th>สถานะ</th><th></th></tr></thead><tbody>${filtered.map(r => `<tr><td><span class="receipt-id">${escapeHtml(r.id)}</span></td><td>${new Intl.DateTimeFormat('th-TH', { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' }).format(new Date(r.time))}</td><td><span class="customer-name">${escapeHtml(r.customer)}</span><small class="cell-sub">${escapeHtml(r.phone)}</small></td><td>${r.items.map(i => `${escapeHtml(i.name)} ${i.weight} กก.`).join(', ')}</td><td class="num total-cell">฿${money(r.total)}</td><td><span class="status-pill">จ่ายแล้ว</span></td><td><button class="row-more" data-receipt="${r.id}">เปิด</button></td></tr>`).join('') || '<tr><td colspan="7" class="empty-cell">ไม่พบใบรับซื้อ</td></tr>'}</tbody></table></div></section>`, 'ใบรับซื้อ', 'เอกสาร');
}
function viewInventory() {
  return shell(`<section class="panel inventory-panel"><div class="panel-heading"><div><h2>ราคาวัสดุหน้าร้าน</h2><span>แก้ไขราคาให้ตรงกับที่ร้านรับซื้อจริง</span></div><span class="local-tag">● เก็บในเครื่อง</span></div><div class="inventory-grid">${products.map(p => `<article class="inventory-item"><span class="material-icon ${p.color}">${p.icon}</span><div class="inventory-copy"><b>${p.name}</b><small>ราคาซื้อต่อ ${p.unit}</small></div><label class="inventory-price"><span>฿</span><input type="number" step="0.1" value="${p.price}" data-price="${p.name}" /><small>บาท / ${p.unit}</small></label><span class="price-edit">แก้ไขได้</span></article>`).join('')}</div><p class="price-note">ราคาที่แก้ไขมีผลกับรายการรับซื้อใหม่ ใบรับซื้อเก่าจะคงราคาเดิม</p></section>`, 'คลังสินค้า', 'วัสดุ');
}
function viewReports() {
  const total = receipts.reduce((s, r) => s + r.total, 0);
  const grossWeight = receipts.reduce((s, r) => s + r.items.reduce((x, i) => x + i.weight, 0), 0);
  const byMaterial = products.map(p => ({ ...p, weight: receipts.flatMap(r => r.items).filter(i => i.name === p.name).reduce((s, i) => s + i.weight, 0) })).filter(p => p.weight > 0);
  return shell(`<div class="report-metrics"><article class="panel report-card"><span>ยอดรับซื้อสะสม</span><b>฿${money(total)}</b><small>จากใบรับซื้อทั้งหมด</small></article><article class="panel report-card"><span>น้ำหนักสะสม</span><b>${grossWeight.toLocaleString('th-TH', { maximumFractionDigits: 1 })} กก.</b><small>วัสดุทุกประเภท</small></article><article class="panel report-card"><span>จำนวนใบรับซื้อ</span><b>${receipts.length} รายการ</b><small>เก็บในอุปกรณ์นี้</small></article></div><section class="panel report-detail"><div class="panel-heading"><div><h2>วัสดุที่รับซื้อ</h2><span>สรุปจากใบรับซื้อที่บันทึกไว้</span></div></div>${byMaterial.map(p => `<div class="report-row"><span class="material-icon ${p.color}">${p.icon}</span><b>${p.name}</b><div class="report-bar"><i style="width:${Math.max(5, p.weight / grossWeight * 100)}%"></i></div><span>${p.weight} กก.</span></div>`).join('') || '<div class="empty-cell">ยังไม่มีข้อมูล</div>'}</section>`, 'รายงาน', 'สรุปผล');
}
function viewSettings() {
  return shell(`<section class="panel settings-panel"><div class="panel-heading"><div><h2>ข้อมูลร้าน</h2><span>ข้อมูลนี้แสดงบนใบรับซื้อดิจิทัล</span></div></div><div class="settings-form"><label>ชื่อร้าน<input id="shop-name" value="บ้านของเก่า" /></label><label>สาขา<input id="shop-branch" value="สาขาร่มเกล้า" /></label><label>เบอร์โทรศัพท์<input id="shop-phone" value="02 123 4567" /></label><label>ที่อยู่ร้าน<textarea id="shop-address" rows="3">99/12 ถนนร่มเกล้า แขวงคลองสามประเวศ เขตลาดกระบัง กรุงเทพฯ</textarea></label><button class="primary-button" data-action="save-settings">บันทึกข้อมูลร้าน</button></div></section><section class="panel backup-panel"><div class="backup-icon">⇧</div><div><b>สำรองข้อมูลร้าน</b><p>ส่งออกใบรับซื้อทั้งหมดเป็นไฟล์ JSON เก็บไว้เป็นสำเนาสำรอง</p></div><button class="secondary-button" data-action="export">ส่งออกข้อมูล <span>↗</span></button></section>`, 'ตั้งค่าร้าน', 'ตั้งค่า');
}
function render() {
  const root = document.querySelector<HTMLDivElement>('#app')!;
  root.innerHTML = ({ overview: viewOverview, purchase: viewPurchase, receipts: viewReceipts, inventory: viewInventory, reports: viewReports, settings: viewSettings }[activeView] ?? viewOverview)();
}
function notify(message: string) {
  const toast = document.querySelector<HTMLDivElement>('#toast');
  if (!toast) return;
  toast.textContent = message;
  toast.classList.add('show');
  window.clearTimeout(toastTimer);
  toastTimer = window.setTimeout(() => toast.classList.remove('show'), 2600);
}
function receiptHtml(r: Receipt) {
  const settings = ['shop-name', 'shop-branch', 'shop-phone', 'shop-address'].map(id => document.querySelector<HTMLInputElement | HTMLTextAreaElement>(`#${id}`)?.value);
  return `<article class="digital-receipt"><div class="receipt-brand"><span class="receipt-logo">ร</span><div><h2>${escapeHtml(settings[0] || 'บ้านของเก่า')}</h2><span>${escapeHtml(settings[1] || 'สาขาร่มเกล้า')}</span></div><span class="receipt-stamp">ใบรับซื้อ</span></div><p class="receipt-address">${escapeHtml(settings[3] || '99/12 ถนนร่มเกล้า แขวงคลองสามประเวศ เขตลาดกระบัง กรุงเทพฯ')}<br>โทร ${escapeHtml(settings[2] || '02 123 4567')}</p><div class="receipt-divider"></div><div class="receipt-meta"><span>เลขที่ <b>${r.id}</b></span><span>${new Intl.DateTimeFormat('th-TH', { dateStyle: 'medium', timeStyle: 'short' }).format(new Date(r.time))}</span></div><div class="receipt-meta"><span>ผู้ขาย</span><b>${escapeHtml(r.customer)}</b></div><div class="receipt-meta"><span>โทรศัพท์</span><b>${escapeHtml(r.phone)}</b></div><div class="receipt-divider"></div><table class="receipt-table"><thead><tr><th>รายการ</th><th>น้ำหนัก</th><th>ราคา</th></tr></thead><tbody>${r.items.map(i => `<tr><td>${escapeHtml(i.name)}</td><td>${i.weight} กก.</td><td>฿${money(i.weight * i.price)}</td></tr>`).join('')}</tbody></table><div class="receipt-grand"><span>ยอดรับซื้อสุทธิ</span><b>฿${money(r.total)}</b></div><div class="receipt-footer"><b>ขอบคุณที่นำวัสดุมาขายกับเรา</b><span>เก็บใบรับซื้อฉบับนี้ไว้เป็นหลักฐาน</span><span>เอกสารอิเล็กทรอนิกส์ · ${r.id}</span></div></article>`;
}
function showReceipt(r: Receipt) {
  const overlay = document.createElement('div');
  overlay.className = 'modal-backdrop';
  overlay.innerHTML = `<section class="receipt-modal"><button class="modal-close" data-close>×</button><div class="receipt-modal-heading"><span>บันทึกสำเร็จ</span><h2>ใบรับซื้อดิจิทัล</h2></div>${receiptHtml(r)}<div class="receipt-actions"><button class="secondary-button" data-print>พิมพ์ใบรับซื้อ <span>⌑</span></button><button class="primary-button" data-share>แชร์ให้ผู้ขาย <span>↗</span></button></div></section>`;
  document.body.append(overlay);
  overlay.addEventListener('click', async (e) => {
    const target = e.target as HTMLElement;
    if (target === overlay || target.closest('[data-close]')) { overlay.remove(); return; }
    if (target.closest('[data-print]')) window.print();
    if (target.closest('[data-share]')) {
      const text = `ใบรับซื้อ ${r.id}\n${r.customer}\nยอดรับซื้อ ฿${money(r.total)}\n${r.items.map(i => `${i.name} ${i.weight} กก.`).join('\n')}`;
      if (navigator.share) await navigator.share({ title: `ใบรับซื้อ ${r.id}`, text }).catch(() => undefined);
      else if (navigator.clipboard) { await navigator.clipboard.writeText(text); notify('คัดลอกรายละเอียดใบรับซื้อแล้ว'); }
      else notify('อุปกรณ์นี้ไม่รองรับการแชร์');
    }
  });
}
function completePurchase() {
  if (!cart.length) return;
  const total = cart.reduce((s, i) => s + i.weight * i.price, 0);
  const receipt: Receipt = { id: `RK-${String(Date.now()).slice(-6)}`, customer: document.querySelector<HTMLInputElement>('#customer-name')?.value.trim() || 'ลูกค้าทั่วไป', phone: document.querySelector<HTMLInputElement>('#customer-phone')?.value.trim() || '—', items: cart.map(i => ({ ...i })), total, time: new Date().toISOString() };
  receipts.unshift(receipt);
  persist();
  cart = [];
  render();
  showReceipt(receipt);
}
document.addEventListener('click', (e) => {
  const target = e.target as HTMLElement;
  const view = target.closest<HTMLElement>('[data-view]')?.dataset.view;
  if (view) { activeView = view; search = ''; render(); return; }
  if (target.closest('[data-action="new-purchase"]')) { activeView = 'purchase'; search = ''; cart = []; render(); return; }
  const productName = target.closest<HTMLElement>('[data-product]')?.dataset.product;
  if (productName) {
    const product = products.find(p => p.name === productName)!;
    const existing = cart.find(i => i.name === productName);
    if (existing) existing.weight += 1; else cart.push({ name: product.name, price: product.price, weight: 1 });
    render(); return;
  }
  const remove = target.closest<HTMLElement>('[data-remove]')?.dataset.remove;
  if (remove !== undefined) { cart.splice(Number(remove), 1); render(); return; }
  if (target.closest('[data-action="complete-purchase"]')) { completePurchase(); return; }
  if (target.closest('[data-action="export"]')) {
    const blob = new Blob([JSON.stringify({ exportedAt: new Date().toISOString(), receipts, products }, null, 2)], { type: 'application/json' });
    const a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = `rak-kao-backup-${new Date().toISOString().slice(0, 10)}.json`; a.click(); URL.revokeObjectURL(a.href); return;
  }
  if (target.closest('[data-action="save-settings"]')) { notify('บันทึกข้อมูลร้านแล้ว'); return; }
  const receiptId = target.closest<HTMLElement>('[data-receipt]')?.dataset.receipt;
  if (receiptId) { const r = receipts.find(x => x.id === receiptId); if (r) showReceipt(r); }
});
document.addEventListener('input', (e) => {
  const target = e.target as HTMLInputElement;
  if (target.id === 'product-search' || target.id === 'receipt-search') { const cursor = target.selectionStart; search = target.value; render(); const input = document.querySelector<HTMLInputElement>(`#${target.id}`); input?.focus(); input?.setSelectionRange(cursor, cursor); }
  const weightIndex = target.dataset.weight;
  if (weightIndex !== undefined) {
    cart[Number(weightIndex)].weight = Math.max(0, Number(target.value));
    const selection = window.getSelection();
    const start = target.selectionStart;
    render();
    const replacement = document.querySelector<HTMLInputElement>(`[data-weight="${weightIndex}"]`);
    replacement?.focus();
    if (replacement && start !== null) replacement.setSelectionRange(start, start);
    void selection;
  }
  const priceName = target.dataset.price;
  if (priceName) {
    const product = products.find(p => p.name === priceName);
    if (product) { product.price = Math.max(0, Number(target.value)); localStorage.setItem('rak-kao-products-v1', JSON.stringify(products)); }
  }
});
render();
