const WEEKDAYS = ['周日', '周一', '周二', '周三', '周四', '周五', '周六']

function pad(n) { return n < 10 ? '0' + n : '' + n }

function key(date) {
  const d = date || new Date()
  return d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate())
}

function parse(k) {
  const parts = String(k).split('-').map(Number)
  return new Date(parts[0], parts[1] - 1, parts[2])
}

function addDays(k, offset) {
  const d = parse(k)
  d.setDate(d.getDate() + offset)
  return key(d)
}

function weekday(k) { return WEEKDAYS[parse(k).getDay()] }

function relDay(k) {
  const today = key()
  if (k === today) return '今天'
  if (k === addDays(today, -1)) return '昨天'
  if (k === addDays(today, -2)) return '前天'
  const d = parse(k)
  return (d.getMonth() + 1) + '月' + d.getDate() + '日 ' + weekday(k)
}

function shortDate(k) {
  const d = parse(k)
  return (d.getMonth() + 1) + '/' + d.getDate()
}

function monthDay(k) {
  const d = parse(k)
  return (d.getMonth() + 1) + '月' + d.getDate() + '日'
}

function thousand(n) {
  const v = Math.round(Number(n) || 0)
  const s = String(Math.abs(v))
  let out = ''
  for (let i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 === 0) out += ','
    out += s[i]
  }
  return (v < 0 ? '-' : '') + out
}

function num(v, digits) {
  const d = typeof digits === 'number' ? digits : 0
  return (Number(v) || 0).toFixed(d)
}

function duration(seconds) {
  const s = Math.max(0, Number(seconds) || 0)
  if (s < 60) return '不到 1 分钟'
  const m = Math.round(s / 60)
  if (m < 60) return m + ' 分钟'
  const h = Math.floor(m / 60)
  const rest = m % 60
  return rest === 0 ? h + ' 小时' : h + ' 小时 ' + rest + ' 分'
}

function daysBetween(from, to) {
  const a = parse(from).getTime()
  const b = parse(to).getTime()
  return Math.round((b - a) / 86400000)
}

module.exports = {
  WEEKDAYS, key, parse, addDays, weekday, relDay, shortDate, monthDay,
  thousand, num, duration, daysBetween,
}
