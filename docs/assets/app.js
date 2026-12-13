/* Data and interaction concepts adapted from the team's table_v.html and figure_i.html. */
'use strict';
(() => {
  const {models, education} = window.AK_DATA;
  const $ = id => document.getElementById(id);
  const number = n => n.toLocaleString('en-US');
  const pct = x => (100 * Math.expm1(x)).toFixed(1) + '%';
  const age = $('age-control'), additional = $('additional-control'), technical = $('technical-control');
  function updateTable() {
    const selected = models.filter(m => m.age_controls === age.checked && m.additional_controls === additional.checked);
    const [ols, iv] = selected;
    const interval = m => `${pct(m.estimate - 1.96 * m.std_error)} to ${pct(m.estimate + 1.96 * m.std_error)}`;
    const rows = [
      ['Estimated earnings difference', pct(ols.estimate), pct(iv.estimate), 'main-result'],
      ['95% uncertainty range', interval(ols), interval(iv), ''],
      ['People in the sample', number(ols.observations), number(iv.observations), '']
    ];
    if (technical.checked) rows.push(
      ['Schooling coefficient (log earnings)', ols.estimate.toFixed(4), iv.estimate.toFixed(4), ''],
      ['Conventional standard error', ols.std_error.toFixed(4), iv.std_error.toFixed(4), ''],
      ['Original Table V column', `(${ols.specification})`, `(${iv.specification})`, '']
    );
    $('earnings-results').innerHTML = rows.map(([label,a,b,cls]) => `<tr class="${cls}"><th scope="row">${label}</th><td>${a}</td><td>${b}</td></tr>`).join('');
    const adjustments = age.checked && additional.checked ? 'age, personal characteristics, and region' : age.checked ? 'age' : additional.checked ? 'personal characteristics and region' : 'birth year only';
    $('earnings-interpretation').textContent = `Accounting for ${adjustments}${age.checked || additional.checked ? ', as well as birth year' : ''}, one extra school year corresponds to ${pct(ols.estimate)} higher weekly earnings using OLS and ${pct(iv.estimate)} using 2SLS. The latter comparison is less precise and relies on instrument validity.`;
  }
  [age, additional, technical].forEach(control => control.addEventListener('change', updateTable));
  updateTable();

  const start = $('year-start'), end = $('year-end'), chart = $('education-chart');
  const checks = [...document.querySelectorAll('.quarter-controls input')];
  const colors = {1:'#205ee9', 2:'#087d78', 3:'#ad6e00', 4:'#8058ae'};
  const ns = 'http://www.w3.org/2000/svg';
  for (let y = 1930; y <= 1939; y++) {
    start.add(new Option(y,y)); end.add(new Option(y,y));
  }
  start.value = '1930'; end.value = '1939';
  function el(tag, attrs, text) {
    const e = document.createElementNS(ns, tag);
    Object.entries(attrs).forEach(([k,v]) => e.setAttribute(k,v));
    if (text !== undefined) e.textContent = text;
    chart.appendChild(e);
    return e;
  }
  function drawChart() {
    chart.replaceChildren();
    $('chart-detail').textContent = 'Hover, tap, or focus a point to inspect it.';
    const a = +start.value, b = +end.value;
    const quarters = checks.filter(c => c.checked).map(c => +c.value);
    const visible = education.filter(d => d.yob >= a && d.yob <= b && quarters.includes(d.qob));
    const x = v => 76 + (v-a)/(b+1-a) * 826;
    const y = v => 320 - (v-12.2)/1.0 * 270;
    el('title', {}, 'Average schooling by year and quarter of birth');
    el('desc', {}, `${visible.length} birth-quarter groups selected. Vertical scale fixed from 12.2 to 13.2 years. Tab through points for details, or expand the data table below.`);
    for (let j=0;j<=5;j++) {
      const value=12.2+j*.2;
      el('line', {x1:76, x2:902, y1:y(value), y2:y(value), stroke:'#e0e7ed', 'stroke-width':1});
      el('text', {x:63, y:y(value)+4, 'text-anchor':'end', 'font-size':13}, value.toFixed(1));
    }
    for (let year=a;year<=b+1;year++) {
      el('text', {x:x(year), y:347, 'text-anchor':'middle', 'font-size':13}, year);
    }
    el('path', {d:'M76 43 V320 H902', fill:'none', stroke:'#9eafbd'});
    el('text', {x:489,y:380,'text-anchor':'middle','font-size':14},'Year of birth');
    el('text', {x:20,y:182,transform:'rotate(-90 20 182)','text-anchor':'middle','font-size':14},'Years of education');
    // Leave gaps when a quarter is hidden: do not imply continuity through missing groups.
    for(let i=1;i<visible.length;i++) {
      const prev=visible[i-1], next=visible[i];
      if(Math.abs(next.birth_quarter-prev.birth_quarter-.25)<1e-8) {
        el('line',{x1:x(prev.birth_quarter),y1:y(prev.mean_educ),x2:x(next.birth_quarter),y2:y(next.mean_educ),stroke:'#9baaba','stroke-width':1.3});
      }
    }
    if(!visible.length) el('text',{x:489,y:180,'text-anchor':'middle','font-size':16},'Select a birth quarter to see its schooling data.');
    visible.forEach(d => {
      const msg = `${d.yob} · Q${d.qob}: ${d.mean_educ.toFixed(4)} years of schooling · ${number(d.n)} people`;
      const circle=el('circle',{cx:x(d.birth_quarter),cy:y(d.mean_educ),r:5.5,fill:colors[d.qob],stroke:'white','stroke-width':1.5,tabindex:0,class:'chart-point','aria-label':msg});
      const tip=document.createElementNS(ns,'title');tip.textContent=msg;circle.appendChild(tip);
      ['mouseenter','focus','click'].forEach(event => circle.addEventListener(event,()=>{$('chart-detail').textContent=msg;}));
      el('text',{x:x(d.birth_quarter),y:y(d.mean_educ)+(d.qob===1?22:-13),'text-anchor':'middle','font-size':12,'pointer-events':'none',style:`fill:${colors[d.qob]}`},`Q${d.qob}`);
    });
    $('chart-count').textContent = `${visible.length} of 40 groups · ${number(visible.reduce((sum,d)=>sum+d.n,0))} people`;
    $('chart-data').innerHTML = visible.length ? visible.map(d => `<tr><th scope="row">${d.yob}</th><td>Q${d.qob}</td><td>${d.mean_educ.toFixed(4)}</td><td>${number(d.n)}</td></tr>`).join('') : '<tr><td colspan="4">No quarters selected.</td></tr>';
  }
  start.addEventListener('change',()=>{if(+start.value>+end.value)end.value=start.value;drawChart();});
  end.addEventListener('change',()=>{if(+end.value<+start.value)start.value=end.value;drawChart();});
  checks.forEach(c=>c.addEventListener('change',drawChart));
  $('reset-chart').addEventListener('click',()=>{start.value='1930';end.value='1939';checks.forEach(c=>c.checked=true);drawChart();});
  drawChart();
})();
