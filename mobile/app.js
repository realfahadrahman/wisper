const $ = (id) => document.getElementById(id);
const draft = $('draft'), result = $('result');
let mode = localStorage.getItem('whispers.mode') || 'natural';
let vocabulary = JSON.parse(localStorage.getItem('whispers.vocabulary') || '[]');

function wordCount(text) { return (text.trim().match(/\S+/g) || []).length; }
function formatText(input) {
  let text = input.replace(/\s+/g, ' ').trim();
  for (const item of [...vocabulary].sort((a,b) => b.heard.length-a.heard.length)) {
    if (!item.heard) continue;
    text = text.replace(new RegExp(`\\b${escapeRegExp(item.heard)}\\b`, 'gi'), item.preferred);
  }
  if (mode !== 'clean') text = text.replace(/\b(um+|uh+|erm|you know|sort of|kind of)\b[,.]?\s*/gi, '');
  text = text.replace(/\s+([,.;:!?])/g, '$1').replace(/([.!?])(?=[A-Za-z])/g, '$1 ').trim();
  if (!text) return '';
  text = text[0].toLocaleUpperCase() + text.slice(1);
  if (!/[.!?]$/.test(text)) text += '.';
  if (mode === 'casual') text = text.replace(/\bI am\b/g, "I'm").replace(/\bdo not\b/g, "don't");
  if (mode === 'email' && !/^(hi |hello |dear )/i.test(text) && !text.includes('\n')) text = `Hello,\n\n${text}\n\nBest,`;
  return text;
}
function escapeRegExp(text) { return text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'); }
function renderWords() {
  $('vocabList').replaceChildren();
  vocabulary.forEach((item, index) => {
    const li = document.createElement('li'), heard = document.createElement('span'), arrow = document.createElement('b'), preferred = document.createElement('span'), remove = document.createElement('button');
    heard.textContent = item.heard; arrow.textContent = '→'; preferred.textContent = item.preferred; remove.textContent = '×'; remove.setAttribute('aria-label', `Remove ${item.heard}`);
    remove.onclick = () => { vocabulary.splice(index,1); persistWords(); };
    li.append(heard, arrow, preferred, remove); $('vocabList').append(li);
  });
  localStorage.setItem('whispers.vocabulary', JSON.stringify(vocabulary));
}
function persistWords() { localStorage.setItem('whispers.vocabulary', JSON.stringify(vocabulary)); renderWords(); }
function setMode(next) { mode = next; localStorage.setItem('whispers.mode', mode); document.querySelectorAll('.mode').forEach(button => button.classList.toggle('active', button.dataset.mode === mode)); }

document.querySelectorAll('.mode').forEach(button => button.addEventListener('click', () => setMode(button.dataset.mode)));
setMode(mode);
renderWords();
draft.addEventListener('input', () => $('count').textContent = `${wordCount(draft.value)} ${wordCount(draft.value) === 1 ? 'word' : 'words'}`);
$('formatButton').onclick = () => { result.value = formatText(draft.value); $('resultWrap').hidden = !result.value; if (!result.value) { $('feedback').textContent = 'Add some words first.'; $('resultWrap').hidden = false; } else { $('feedback').textContent = ''; } };
$('copyButton').onclick = async () => { try { await navigator.clipboard.writeText(result.value); $('feedback').textContent = 'Copied. Paste it wherever you need it.'; } catch { result.focus(); result.select(); $('feedback').textContent = 'Select and copy your text.'; } };
$('shareButton').onclick = async () => { if (navigator.share) { try { await navigator.share({text: result.value}); } catch {} } else { await $('copyButton').onclick(); } };
$('settingsToggle').onclick = () => { $('settings').hidden = !$('settings').hidden; if (!$('settings').hidden) $('settings').scrollIntoView({behavior:'smooth',block:'nearest'}); };
$('closeSettings').onclick = () => $('settings').hidden = true;
$('addWord').onclick = () => { const from = $('heard').value.trim(), to = $('preferred').value.trim(); if (!from || !to) return; vocabulary.push({heard:from, preferred:to}); persistWords(); $('heard').value=''; $('preferred').value=''; };
$('exportButton').onclick = () => { const blob = new Blob([JSON.stringify({format:'whispers-vocabulary',version:1,corrections:vocabulary},null,2)],{type:'application/json'}); const a = document.createElement('a'); a.href=URL.createObjectURL(blob); a.download='whispers-vocabulary.json'; a.click(); URL.revokeObjectURL(a.href); };
$('importFile').onchange = async (event) => { const file=event.target.files[0]; if (!file) return; try { const data=JSON.parse(await file.text()); const rows=Array.isArray(data)?data:(data.corrections||data.vocabulary||[]); vocabulary=[...vocabulary,...rows.map(row=>({heard:row.heard||row.from||row.source||'',preferred:row.preferred||row.to||row.target||''})).filter(row=>row.heard&&row.preferred)]; persistWords(); $('feedback').textContent='Vocabulary imported.'; } catch { $('feedback').textContent='Could not read that JSON file.'; } event.target.value=''; };

const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition;
if (SpeechRecognition) {
  const recognition = new SpeechRecognition(); recognition.continuous = true; recognition.interimResults = true;
  let finalText = '';
  $('voiceButton').hidden = false; $('voiceHint').textContent = 'You can dictate here, or use the microphone on your phone keyboard.';
  $('voiceButton').onclick = () => {
    const active = $('voiceButton').dataset.active === 'true';
    if (active) { recognition.stop(); $('voiceButton').dataset.active='false'; $('voiceLabel').textContent='Dictate here'; return; }
    finalText = draft.value ? `${draft.value} ` : ''; recognition.start(); $('voiceButton').dataset.active='true'; $('voiceLabel').textContent='Listening… tap to finish';
  };
  recognition.onresult = (event) => { let interim=''; for (let i=event.resultIndex;i<event.results.length;i++) { if(event.results[i].isFinal) finalText += event.results[i][0].transcript+' '; else interim += event.results[i][0].transcript; } draft.value=finalText+interim; draft.dispatchEvent(new Event('input')); };
  recognition.onerror = () => { $('voiceButton').dataset.active='false'; $('voiceLabel').textContent='Dictate here'; };
  recognition.onend = () => { $('voiceButton').dataset.active='false'; $('voiceLabel').textContent='Dictate here'; };
}

if ('serviceWorker' in navigator && location.protocol !== 'file:') navigator.serviceWorker.register('./sw.js').catch(()=>{});
