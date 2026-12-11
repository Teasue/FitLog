import { num, round, avg, sum, todayKey, addDays } from './util.js';
import { ACTIVITY_LEVELS } from './data.js';

export function dayStats(state, key) {
  const d = state.days[key];
  const meals = d?.meals || [];
  const n = { kcal: 0, p: 0, c: 0, f: 0 };
  for (const m of meals) {
    n.kcal += num(m.kcal);
    n.p += num(m.p);
    n.c += num(m.c);
    n.f += num(m.f);
  }
  const workouts = d?.workouts || [];
  const volume = sum(workouts, (w) => sum(w.sets || [], (s) => (s.done ? num(s.weight) * num(s.reps) : 0)));
  return {
    key,
    has: meals.length + workouts.length + (num(d?.water) > 0 ? 1 : 0) + (num(d?.weight) > 0 ? 1 : 0) > 0,
    kcal: n.kcal,
    p: n.p,
    c: n.c,
    f: n.f,
    meals: meals.length,
    water: num(d?.water),
    weight: num(d?.weight) || null,
    bodyFat: num(d?.bodyFat) || null,
    workouts: workouts.length,
    volume,
    minutes: sum(workouts, (w) => (w.end && w.start ? (w.end - w.start) / 60000 : 0)),
  };
}

export function buildSummary(state, span = 7) {
  const today = todayKey();
  const keys = Array.from({ length: span }, (_, i) => addDays(today, -(span - 1 - i)));
  const days = keys.map((k) => dayStats(state, k));
  const logged = days.filter((d) => d.meals > 0);
  const g = state.goals;

  const kcalAvg = logged.length ? avg(logged, (d) => d.kcal) : 0;
  const pAvg = logged.length ? avg(logged, (d) => d.p) : 0;
  const cAvg = logged.length ? avg(logged, (d) => d.c) : 0;
  const fAvg = logged.length ? avg(logged, (d) => d.f) : 0;
  const trainingDays = days.filter((d) => d.workouts > 0).length;
  const volume = sum(days, (d) => d.volume);
  const waterDays = days.filter((d) => d.water >= g.water * 0.9).length;
  const waterAvg = avg(days, (d) => d.water);

  const prevKeys = Array.from({ length: span }, (_, i) => addDays(today, -(span * 2 - 1 - i)));
  const prevVolume = sum(prevKeys, (k) => dayStats(state, k).volume);
  const prevTraining = prevKeys.filter((k) => dayStats(state, k).workouts > 0).length;

  const weights = days.filter((d) => d.weight);
  const weightStart = weights.length ? weights[0].weight : null;
  const weightLast = weights.length ? weights[weights.length - 1].weight : null;

  const proteinHit = logged.filter((d) => d.p >= g.protein * 0.9).length;
  const kcalHit = logged.filter((d) => Math.abs(d.kcal - g.kcal) <= g.kcal * 0.1).length;

  return {
    span,
    loggedDays: logged.length,
    kcalAvg: round(kcalAvg),
    pAvg: round(pAvg),
    cAvg: round(cAvg),
    fAvg: round(fAvg),
    goals: { ...g },
    trainingDays,
    weeklyTarget: g.workoutsPerWeek,
    volume: round(volume),
    prevVolume: round(prevVolume),
    prevTraining,
    waterAvg: round(waterAvg),
    waterDays,
    weightStart,
    weightLast,
    weightDelta: weightStart && weightLast ? round(weightLast - weightStart, 1) : null,
    proteinHit,
    kcalHit,
    streak: streakOf(state),
    targetWeight: num(state.profile.targetWeight) || null,
  };
}

function streakOf(state) {
  let n = 0;
  let k = todayKey();
  if (!dayStats(state, k).has) k = addDays(k, -1);
  while (dayStats(state, k).has) {
    n++;
    k = addDays(k, -1);
  }
  return n;
}

export function analyze(state) {
  const s = buildSummary(state, 7);
  const g = s.goals;
  const insights = [];
  let score = 50;

  const calDev = g.kcal ? (s.kcalAvg - g.kcal) / g.kcal : 0;
  if (s.loggedDays === 0) {
    insights.push({
      tone: 'info',
      icon: 'sparkles',
      title: '先记录一天，AI 才能开始分析',
      text: '记下今天吃的东西和训练，7 天后这里会给出你的热量、蛋白和训练趋势判断。',
    });
    return { score: 0, headline: '还没有足够数据', insights, summary: s, tips: [] };
  }

  if (s.loggedDays >= 3 && Math.abs(calDev) <= 0.1) {
    score += 15;
    insights.push({
      tone: 'good',
      icon: 'target',
      title: '热量控制很稳',
      text: `近 ${s.loggedDays} 天平均 ${s.kcalAvg} kcal，和目标只差 ${Math.round(Math.abs(s.kcalAvg - g.kcal))} kcal。保持这个节奏，体重会按预期变化。`,
    });
  } else if (calDev > 0.1) {
    score += Math.abs(calDev) < 0.2 ? 8 : 2;
    insights.push({
      tone: 'warn',
      icon: 'flame',
      title: '热量偏高',
      text: `平均每天超出目标 ${Math.round(s.kcalAvg - g.kcal)} kcal，一周累计多出约 ${Math.round((s.kcalAvg - g.kcal) * 7)} kcal（≈ ${Math.round(((s.kcalAvg - g.kcal) * 7) / 77)} g 脂肪）。先从减掉一份主食或含糖饮料开始。`,
    });
  } else if (calDev < -0.1) {
    score += Math.abs(calDev) < 0.2 ? 8 : 2;
    insights.push({
      tone: 'warn',
      icon: 'info',
      title: '吃得太少了',
      text: `平均比目标少 ${Math.round(g.kcal - s.kcalAvg)} kcal。长期过低容易掉肌肉、代谢下降，不建议再往下压。`,
    });
  }

  const pRatio = g.protein ? s.pAvg / g.protein : 0;
  if (pRatio >= 0.95) {
    score += 12;
    insights.push({
      tone: 'good',
      icon: 'bolt',
      title: '蛋白质达标',
      text: `平均 ${s.pAvg} g/天，达到目标的 ${Math.round(pRatio * 100)}%。${s.trainingDays >= 2 ? '训练日这个量足够支持肌肉合成。' : '如果开始力量训练，可以再提高 10%。'}`,
    });
  } else {
    score += pRatio >= 0.8 ? 7 : pRatio >= 0.6 ? 3 : 0;
    insights.push({
      tone: pRatio >= 0.8 ? 'info' : 'warn',
      icon: 'bolt',
      title: '蛋白质还差一点',
      text: `平均 ${s.pAvg} g，目标 ${g.protein} g，还差约 ${Math.round(g.protein - s.pAvg)} g。相当于 ${Math.max(1, Math.round((g.protein - s.pAvg) / 25))} 份鸡胸肉或 ${Math.max(1, Math.round((g.protein - s.pAvg) / 6))} 个鸡蛋。`,
    });
  }

  if (s.trainingDays >= s.weeklyTarget) {
    score += 12;
    insights.push({
      tone: 'good',
      icon: 'trophy',
      title: '训练频率达成',
      text: `本周完成 ${s.trainingDays} 次训练，达标。总容量 ${s.volume.toLocaleString('zh-CN')} kg。${s.prevVolume > 0 ? `比上一周期 ${s.volume >= s.prevVolume ? '提升' : '下降'} ${Math.abs(Math.round(((s.volume - s.prevVolume) / s.prevVolume) * 100))}%。` : ''}`,
    });
  } else {
    score += s.trainingDays >= s.weeklyTarget - 1 ? 8 : s.trainingDays > 0 ? 4 : 0;
    insights.push({
      tone: 'info',
      icon: 'dumbbell',
      title: `本周还差 ${s.weeklyTarget - s.trainingDays} 次训练`,
      text:
        s.trainingDays === 0
          ? `这 7 天还没有训练记录。从 20 分钟的推/拉/腿任意一节开始，比等「有空再练」更有效。`
          : `已经练了 ${s.trainingDays} 次，再安排 ${s.weeklyTarget - s.trainingDays} 次就达标。优先补齐大肌群。`,
    });
  }

  if (s.waterAvg < g.water * 0.8) {
    insights.push({
      tone: 'info',
      icon: 'droplet',
      title: '喝水偏少',
      text: `平均每天 ${Math.round(s.waterAvg)} ml，目标是 ${g.water} ml。训练日每多练 1 小时，额外补 500–700 ml。`,
    });
    score += 2;
  } else {
    score += 6;
  }

  if (s.weightDelta != null && s.targetWeight) {
    const toGoal = round(s.weightLast - s.targetWeight, 1);
    const losing = s.targetWeight < s.weightLast;
    const goodDir = losing ? s.weightDelta <= 0 : s.weightDelta >= 0;
    insights.push({
      tone: goodDir ? 'good' : 'warn',
      icon: 'scale',
      title: `体重 ${s.weightLast} kg（7 天 ${s.weightDelta > 0 ? '+' : ''}${s.weightDelta} kg）`,
      text:
        Math.abs(toGoal) < 0.5
          ? '已经到达目标体重，接下来把重心放在围度与训练表现上。'
          : `距离目标 ${s.targetWeight} kg 还有 ${Math.abs(toGoal)} kg。${goodDir ? '方向正确，保持即可。' : '方向反了，先检查热量记录是否漏记了零食和饮料。'}`,
    });
  }

  if (s.streak >= 3) {
    score += 5;
  }

  if (s.proteinHit >= Math.max(3, Math.floor(s.loggedDays * 0.6))) {
    insights.push({
      tone: 'good',
      icon: 'check',
      title: `蛋白质达标 ${s.proteinHit} 天`,
      text: '蛋白摄入稳定，是这周最值得保持的习惯。',
    });
  }

  score = Math.min(100, Math.round(score));
  const headline =
    score >= 85 ? '这周状态很棒' : score >= 70 ? '整体在正轨上' : score >= 55 ? '有进步空间' : '先从一两件小事改起';

  const tips = buildTips(s, state);
  return { score, headline, insights: insights.slice(0, 5), summary: s, tips };
}

function buildTips(s, state) {
  const g = s.goals;
  const tips = [];
  if (s.pAvg < g.protein * 0.9) {
    tips.push(`每餐加 1 份高蛋白（鸡胸 150g / 鸡蛋 2 个 / 希腊酸奶 150g），一天可多 ${Math.round((g.protein - s.pAvg) / 3)} g 蛋白。`);
  }
  if (s.kcalAvg > g.kcal * 1.1) {
    tips.push('把含糖饮料换成无糖茶或气泡水，通常一天能省下 150–250 kcal。');
  }
  if (s.trainingDays < s.weeklyTarget) {
    tips.push(`本周固定 ${s.weeklyTarget - s.trainingDays} 个训练时段写进日历，到点直接按模板开练。`);
  }
  if (s.waterAvg < g.water * 0.8) {
    tips.push('在桌上放一个 1L 水壶，上午、下午各喝完一壶，晚上补剩下的目标量。');
  }
  if (s.weightDelta == null) {
    tips.push('每天起床后空腹称重并记录，7 天平均值比单日数字更能反映真实变化。');
  }
  if (!tips.length) {
    tips.push('维持当前节奏，下周尝试把某个动作的重量或次数提高一点点，渐进超负荷。');
  }
  return tips.slice(0, 3);
}

export function todayFocus(state) {
  const g = state.goals;
  const t = dayStats(state, todayKey());
  const left = Math.round(g.kcal - t.kcal);
  const proteinLeft = Math.round(g.protein - t.p);
  const waterLeft = Math.round(g.water - t.water);
  const lines = [];
  if (t.meals === 0) lines.push('今天还没记录饮食');
  else if (left > 0) lines.push(`还可以吃 ${left} kcal`);
  else lines.push(`已超出目标 ${Math.abs(left)} kcal`);
  if (proteinLeft > 0) lines.push(`蛋白还差 ${proteinLeft} g`);
  if (waterLeft > 0) lines.push(`再喝 ${waterLeft} ml 水`);
  if (t.workouts === 0) lines.push('还没训练');
  return lines;
}

export function autoGoals(profile) {
  const { sex, age, height, weight, activity } = profile;
  const w = num(weight, 70);
  const h = num(height, 175);
  const a = num(age, 28);
  const bmr = sex === 'female' ? 10 * w + 6.25 * h - 5 * a - 161 : 10 * w + 6.25 * h - 5 * a + 5;
  const factor = ACTIVITY_LEVELS.find((x) => x.id === activity)?.factor || 1.55;
  const tdee = bmr * factor;
  const kcal = Math.round((tdee * 0.85) / 10) * 10;
  const protein = Math.round(w * 2.0);
  const fat = Math.round((kcal * 0.25) / 9);
  const carbs = Math.round(Math.max(0, (kcal - protein * 4 - fat * 9) / 4));
  return { kcal, protein, carbs, fat, water: Math.round((w * 35) / 100) * 100, bmr: Math.round(bmr), tdee: Math.round(tdee) };
}

export async function askAI(state, analysis) {
  const ai = state.settings.ai || {};
  const base = (ai.baseUrl || '').trim().replace(/\/+$/, '');
  if (!base) throw new Error('请先在「设置 → AI 教练」里填写接口地址');
  if (!ai.apiKey) throw new Error('请先在「设置 → AI 教练」里填写 API Key');

  const s = analysis.summary;
  const payload = {
    周期: `近 ${s.span} 天`,
    目标: { 热量: s.goals.kcal, 蛋白质: s.goals.protein, 碳水: s.goals.carbs, 脂肪: s.goals.fat, 饮水ml: s.goals.water, 每周训练: s.goals.weeklyTarget },
    实际: {
      记录天数: s.loggedDays,
      平均热量: s.kcalAvg,
      平均蛋白质: s.pAvg,
      平均碳水: s.cAvg,
      平均脂肪: s.fAvg,
      训练次数: s.trainingDays,
      训练总容量kg: s.volume,
      上次同周期容量kg: s.prevVolume,
      平均饮水ml: s.waterAvg,
      体重变化kg: s.weightDelta,
      当前体重: s.weightLast,
      目标体重: s.targetWeight,
      连续记录天数: s.streak,
    },
    画像: { 性别: state.profile.sex === 'female' ? '女' : '男', 年龄: state.profile.age, 身高: state.profile.height, 目标: state.profile.targetWeight < state.profile.weight ? '减脂' : '增肌/维持' },
  };

  const res = await fetch(`${base}/chat/completions`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${ai.apiKey}` },
    body: JSON.stringify({
      model: ai.model || 'gpt-4o-mini',
      temperature: 0.6,
      max_tokens: 800,
      messages: [
        {
          role: 'system',
          content:
            '你是一位严谨、务实的健身与营养教练。根据用户的结构化记录数据，用简体中文给出 3 条具体、可执行、带数字的建议，总字数 260 字以内。用「1. 2. 3.」编号，不要使用 Markdown 标题，不要做疾病诊断，不要编造数据。最后单独一行给一句不超过 20 字的鼓励。',
        },
        { role: 'user', content: '这是我的训练与饮食数据：\n' + JSON.stringify(payload, null, 2) },
      ],
    }),
  });

  if (!res.ok) {
    const txt = await res.text().catch(() => '');
    throw new Error(`接口返回 ${res.status}${txt ? '：' + txt.slice(0, 140) : ''}`);
  }
  const json = await res.json();
  const text = json?.choices?.[0]?.message?.content;
  if (!text) throw new Error('接口没有返回内容，请检查模型名称');
  return text.trim();
}

export function renderRich(text) {
  const inline = (s) =>
    String(s)
      .replace(/[&<>]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' }[c]))
      .replace(/\*\*(.+?)\*\*/g, '<b>$1</b>');
  const out = [];
  let list = [];
  const flush = () => {
    if (list.length) {
      out.push('<ul>' + list.join('') + '</ul>');
      list = [];
    }
  };
  for (const raw of String(text).split(/\n/)) {
    const line = raw.trim();
    if (!line) {
      flush();
      continue;
    }
    if (/^[-•*]\s+/.test(line)) {
      list.push('<li>' + inline(line.replace(/^[-•*]\s+/, '')) + '</li>');
    } else {
      flush();
      out.push('<p>' + inline(line) + '</p>');
    }
  }
  flush();
  return out.join('');
}
