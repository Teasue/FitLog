const store = require('../../utils/store')
const coach = require('../../utils/coach')

Page({
  data: { score: 0, headline: '', insights: [], tips: [], summary: {}, tone: '#FF8A3D' },

  onShow() {
    const r = coach.fullReport(store)
    this.setData({
      score: r.score,
      headline: r.headline,
      insights: (r.insights || []).map(i => Object.assign({}, i, {
        color: i.tone === 'good' ? '#4ADE80' : (i.tone === 'warn' ? '#FBBF24' : '#4FC3F7'),
        bg: i.tone === 'good' ? 'rgba(74,222,128,0.12)' : (i.tone === 'warn' ? 'rgba(251,191,36,0.12)' : 'rgba(79,195,247,0.12)'),
      })),
      tips: r.tips || [],
      summary: r.summary,
      tone: r.score >= 80 ? '#4ADE80' : (r.score >= 60 ? '#FF8A3D' : '#FBBF24'),
    })
  },
})
