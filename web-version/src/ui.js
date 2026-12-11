import { esc, clamp } from './util.js';

const P = {
  home: '<path d="M4 10.5 12 4l8 6.5"/><path d="M6 9.5V20h12V9.5"/><path d="M10 20v-5h4v5"/>',
  dumbbell:
    '<path d="M6.5 7.5v9M3.5 9.5v5M17.5 7.5v9M20.5 9.5v5M6.5 12h11"/>',
  bowl: '<path d="M3 11h18a9 9 0 0 1-18 0Z"/><path d="M8 7.5c0-1.5 1-2 1-3.5M12 7.5c0-1.5 1-2 1-3.5M16 7.5c0-1.5 1-2 1-3.5"/>',
  chart: '<path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/>',
  body:
    '<circle cx="12" cy="5" r="2.6"/><path d="M12 8v6M12 14l-3 7M12 14l3 7M7 10.5 12 12l5-1.5"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  chevron: '<path d="m9 5 7 7-7 7"/>',
  chevronDown: '<path d="m6 9 6 6 6-6"/>',
  gear:
    '<circle cx="12" cy="12" r="3.2"/><path d="M19.4 15a1.7 1.7 0 0 0 .34 1.87l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.7 1.7 0 0 0-1.87-.34 1.7 1.7 0 0 0-1.03 1.56V21a2 2 0 1 1-4 0v-.09A1.7 1.7 0 0 0 8.9 19.3a1.7 1.7 0 0 0-1.87.34l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.7 1.7 0 0 0 .34-1.87 1.7 1.7 0 0 0-1.56-1.03H3a2 2 0 1 1 0-4h.09A1.7 1.7 0 0 0 4.7 8.9a1.7 1.7 0 0 0-.34-1.87l-.06-.06A2 2 0 1 1 7.13 4.1l.06.06a1.7 1.7 0 0 0 1.87.34H9.1a1.7 1.7 0 0 0 1.03-1.56V3a2 2 0 1 1 4 0v.09a1.7 1.7 0 0 0 1.03 1.56 1.7 1.7 0 0 0 1.87-.34l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.7 1.7 0 0 0-.34 1.87V9.1a1.7 1.7 0 0 0 1.56 1.03H21a2 2 0 1 1 0 4h-.09a1.7 1.7 0 0 0-1.51 1.03Z"/>',
  droplet: '<path d="M12 3.5s6 6.2 6 10.2a6 6 0 0 1-12 0c0-4 6-10.2 6-10.2Z"/>',
  flame: '<path d="M12 3s5.5 4.4 5.5 9.2A5.5 5.5 0 0 1 12 21a5.5 5.5 0 0 1-5.5-5.8C6.5 10.6 12 3 12 3Z"/><path d="M12 17.5c1.4 0 2.4-1 2.4-2.3 0-1.7-2.4-4-2.4-4s-2.4 2.3-2.4 4c0 1.3 1 2.3 2.4 2.3Z"/>',
  sparkles:
    '<path d="M12 3.5 13.6 8 18 9.5 13.6 11 12 15.5 10.4 11 6 9.5 10.4 8 12 3.5Z"/><path d="M18.5 15.5 19.4 18l2.5.9-2.5.9-.9 2.5-.9-2.5-2.5-.9 2.5-.9.9-2.5Z"/>',
  x: '<path d="M6 6l12 12M18 6 6 18"/>',
  check: '<path d="m5 13 4.5 4.5L19 7"/>',
  trash: '<path d="M4 7h16M9 7V4.5h6V7M6.5 7l1 13h9l1-13"/><path d="M10.5 11v5M13.5 11v5"/>',
  star: '<path d="m12 3.6 2.6 5.4 5.9.8-4.3 4.1 1 5.9-5.2-2.9-5.2 2.9 1-5.9L3.5 9.8l5.9-.8L12 3.6Z"/>',
  play: '<path d="M7 4.5v15l13-7.5-13-7.5Z"/>',
  timer: '<circle cx="12" cy="13" r="8"/><path d="M12 9v4l2.5 2M9 2h6"/>',
  edit: '<path d="M4 20h4l10-10a2.5 2.5 0 0 0-3.5-3.5L4.5 16.5 4 20Z"/>',
  back: '<path d="M15 4.5 7.5 12 15 19.5"/>',
  calendar: '<rect x="3.5" y="5" width="17" height="16" rx="3"/><path d="M8 3v4M16 3v4M3.5 10h17"/>',
  scale: '<rect x="3.5" y="5" width="17" height="15" rx="4"/><path d="M8 10.5a4 4 0 0 1 8 0"/><path d="M12 10.5V14"/>',
  trophy: '<path d="M8 4h8v6a4 4 0 0 1-8 0V4Z"/><path d="M8 6H5v2a3 3 0 0 0 3 3M16 6h3v2a3 3 0 0 1-3 3"/><path d="M12 14v4M8.5 21h7"/>',
  info: '<circle cx="12" cy="12" r="8.5"/><path d="M12 11v5.5M12 8v.5"/>',
  refresh: '<path d="M20 11a8 8 0 1 0-2.6 6.3"/><path d="M20 5v6h-6"/>',
  download: '<path d="M12 4v11M7.5 11 12 15.5 16.5 11M5 19h14"/>',
  upload: '<path d="M12 20V9M7.5 13 12 8.5 16.5 13M5 4h14"/>',
  moon: '<path d="M20 14.5A8.5 8.5 0 1 1 9.5 4a7 7 0 0 0 10.5 10.5Z"/>',
  sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2.5v2M12 19.5v2M2.5 12h2M19.5 12h2M5 5l1.5 1.5M17.5 17.5 19 19M19 5l-1.5 1.5M6.5 17.5 5 19"/>',
  sunrise: '<path d="M12 3.5v4M4.5 20h15M6.5 20a5.5 5.5 0 0 1 11 0"/><path d="M4 11l1.5 1.5M20 11l-1.5 1.5"/>',
  apple: '<path d="M12 7.5c-1-1-2.3-1.6-3.6-1.4C6.3 6.4 5 8.8 5 11.4c0 4 3 9.1 5.4 9.1 1 0 1.3-.5 1.6-.5s.6.5 1.6.5C16 20.5 19 15.4 19 11.4c0-2.6-1.3-5-3.4-5.3-1.3-.2-2.6.4-3.6 1.4Z"/><path d="M12 7.5c0-2 1.2-3.6 3-4"/>',
  search: '<circle cx="11" cy="11" r="6.5"/><path d="m16 16 4.5 4.5"/>',
  clock: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>',
  target: '<circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="12" r="4.5"/><circle cx="12" cy="12" r="1"/>',
  bolt: '<path d="M13 2 5 13.5h6L10 22l8-11.5h-6L13 2Z"/>',
  copy: '<rect x="8" y="8" width="12" height="12" rx="3"/><path d="M16 8V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h2"/>',
  key: '<circle cx="8" cy="14" r="4"/><path d="m11 11 8-8M16 6l2 2M19 3l2 2"/>',
};

export function icon(name, size = 22, extra = '') {
  return `<svg class="ic ${extra}" viewBox="0 0 24 24" width="${size}" height="${size}" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${P[name] || P.info}</svg>`;
}

export function ring({ value, max, size = 132, stroke = 11, color = 'var(--accent)', track = 'rgba(255,255,255,.13)', center = '', sub = '', over = false }) {
  const r = (size - stroke) / 2;
  const c = 2 * Math.PI * r;
  const ratio = max > 0 ? clamp(value / max, 0, 1) : 0;
  return `<div class="ring" style="width:${size}px;height:${size}px">
    <svg viewBox="0 0 ${size} ${size}" width="${size}" height="${size}">
      <circle cx="${size / 2}" cy="${size / 2}" r="${r}" fill="none" stroke="${track}" stroke-width="${stroke}"/>
      <circle class="ring__bar ${over ? 'is-over' : ''}" cx="${size / 2}" cy="${size / 2}" r="${r}" fill="none" stroke="${color}"
        stroke-width="${stroke}" stroke-linecap="round" stroke-dasharray="${c}"
        stroke-dashoffset="${c * (1 - ratio)}" transform="rotate(-90 ${size / 2} ${size / 2})"/>
    </svg>
    <div class="ring__label">
      <div class="ring__value">${center}</div>
      <div class="ring__sub">${sub}</div>
    </div>
  </div>`;
}

export function macroBar({ label, value, max, color, unit = 'g' }) {
  const p = max > 0 ? clamp((value / max) * 100, 0, 100) : 0;
  const overflow = max > 0 && value > max * 1.02;
  return `<div class="macro">
    <div class="macro__top"><span class="macro__name">${label}</span><span class="macro__val">${Math.round(value)}<i>/${Math.round(max)}${unit}</i></span></div>
    <div class="macro__track"><div class="macro__fill ${overflow ? 'is-over' : ''}" style="width:${p}%;background:${color}"></div></div>
  </div>`;
}

export function toast(message, { tone = 'default', duration = 2200 } = {}) {
  const root = document.getElementById('toast-root');
  const el = document.createElement('div');
  el.className = `toast toast--${tone}`;
  el.textContent = message;
  root.appendChild(el);
  requestAnimationFrame(() => el.classList.add('is-in'));
  setTimeout(() => {
    el.classList.remove('is-in');
    setTimeout(() => el.remove(), 260);
  }, duration);
}

let openSheetEl = null;

export function openSheet({ title = '', subtitle = '', content = '', onMount, actions = '', size = 'auto', closable = true }) {
  closeSheet(true);
  const root = document.getElementById('sheet-root');
  const wrap = document.createElement('div');
  wrap.className = 'sheet-wrap';
  wrap.innerHTML = `
    <div class="sheet-backdrop"></div>
    <section class="sheet sheet--${size}" role="dialog" aria-modal="true" aria-label="${esc(title)}">
      <header class="sheet__head">
        <div class="sheet__grab"></div>
        <div class="sheet__headrow">
          <div class="sheet__titles">
            ${title ? `<h2 class="sheet__title">${esc(title)}</h2>` : ''}
            ${subtitle ? `<p class="sheet__sub">${subtitle}</p>` : ''}
          </div>
          ${closable ? `<button class="iconbtn sheet__close" data-sheet-close aria-label="关闭">${icon('x', 18)}</button>` : ''}
        </div>
      </header>
      <div class="sheet__body"></div>
      ${actions ? `<footer class="sheet__foot">${actions}</footer>` : ''}
    </section>`;
  root.appendChild(wrap);
  wrap.querySelector('.sheet__body').innerHTML = content;
  if (actions) wrap.querySelector('.sheet__foot').innerHTML = actions;

  const sheet = wrap.querySelector('.sheet');
  let startY = null;
  let delta = 0;
  const grab = wrap.querySelector('.sheet__head');
  grab.addEventListener('touchstart', (e) => {
    if (sheet.querySelector('.sheet__body').scrollTop > 4) return;
    startY = e.touches[0].clientY;
    sheet.style.transition = 'none';
  });
  grab.addEventListener('touchmove', (e) => {
    if (startY == null) return;
    delta = Math.max(0, e.touches[0].clientY - startY);
    sheet.style.transform = `translateY(${delta}px)`;
  });
  grab.addEventListener('touchend', () => {
    sheet.style.transition = '';
    sheet.style.transform = '';
    if (delta > 110) closeSheet();
    startY = null;
    delta = 0;
  });

  wrap.querySelector('.sheet-backdrop').addEventListener('click', () => closable && closeSheet());
  wrap.querySelectorAll('[data-sheet-close]').forEach((b) => b.addEventListener('click', () => closeSheet()));

  openSheetEl = { wrap, close: closeSheet };
  requestAnimationFrame(() => wrap.classList.add('is-open'));
  onMount?.(wrap, { close: closeSheet });
  return openSheetEl;
}

export function closeSheet(immediate = false) {
  if (!openSheetEl) return;
  const { wrap } = openSheetEl;
  openSheetEl = null;
  wrap.classList.remove('is-open');
  const done = () => wrap.remove();
  if (immediate) done();
  else setTimeout(done, 320);
}

export function confirmDialog({ title = '确认操作', message = '', okText = '确定', cancelText = '取消', danger = false }) {
  return new Promise((resolve) => {
    const s = openSheet({
      size: 'compact',
      content: `<div class="confirm">
        <h3>${esc(title)}</h3>
        <p>${esc(message)}</p>
        <div class="confirm__actions">
          <button class="btn btn--ghost" data-no>${esc(cancelText)}</button>
          <button class="btn ${danger ? 'btn--danger' : 'btn--primary'}" data-yes>${esc(okText)}</button>
        </div>
      </div>`,
      onMount: (wrap) => {
        wrap.querySelector('[data-no]').addEventListener('click', () => {
          closeSheet();
          resolve(false);
        });
        wrap.querySelector('[data-yes]').addEventListener('click', () => {
          closeSheet();
          resolve(true);
        });
      },
    });
    s.wrap.querySelector('.sheet__close')?.addEventListener('click', () => resolve(false));
    s.wrap.querySelector('.sheet-backdrop').addEventListener('click', () => resolve(false));
  });
}

export function emptyState({ iconName = 'info', title = '', text = '', action = '' }) {
  return `<div class="empty">
    <div class="empty__ic">${icon(iconName, 26)}</div>
    <h4>${esc(title)}</h4>
    <p>${esc(text)}</p>
    ${action || ''}
  </div>`;
}

export function statTile({ label, value, unit = '', foot = '', accent = false }) {
  return `<div class="tile ${accent ? 'tile--accent' : ''}">
    <div class="tile__label">${esc(label)}</div>
    <div class="tile__value">${value}${unit ? `<i>${unit}</i>` : ''}</div>
    ${foot ? `<div class="tile__foot">${foot}</div>` : ''}
  </div>`;
}
