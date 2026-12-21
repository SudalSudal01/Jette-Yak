import test from 'node:test';
import assert from 'node:assert/strict';
import { createPortfolioTransport } from './demoTransport.js';

const origin = 'https://demo.test';
function fixture() {
  const outbound = [];
  return [createPortfolioTransport(async (url, options) => {
    outbound.push({ url, options });
    return new Response(JSON.stringify({ items: [{ itemSeq: 'DEMO001', itemName: '예시약 파랑' }] }));
  }, origin), outbound];
}
test('non-demo searches and external calls never reach the network', async () => {
  const [fetch, outbound] = fixture();
  assert.deepEqual((await (await fetch('/api/medications/search?q=private')).json()).items, []);
  assert.equal((await fetch('https://example.com/api/chat')).status, 403);
  assert.equal(outbound.length, 0);
});
test('original calendar search uses real catalog and adapts the field shape', async () => {
  const [fetch, outbound] = fixture();
  const r = await fetch('/api/calendar/search-medications?keyword='+encodeURIComponent('예시약'));
  assert.equal((await r.json())[0].medicationId, 'DEMO001');
  assert.equal(outbound.length, 1);
  assert.match(outbound[0].url, /^\/api\/medications\/search\?/);
});
test('calendar payload discards visitor text and remembers only selected demo values', async () => {
  const [fetch, outbound] = fixture();
  assert.equal((await fetch('/api/calendar', {method:'POST',body:JSON.stringify({medicationId:'REAL',type:'regular'})})).status, 400);
  await fetch('/api/calendar', { method:'POST', body:JSON.stringify({
    medicationId:'DEMO001',type:'regular',name:'private',repeatDays:90,alarmEnabled:1,
    scheduledDate:'2026-12-21',scheduledTime:'09:15',
  })});
  assert.deepEqual(JSON.parse(outbound[0].options.body), {
    medicationId:'DEMO001',type:'regular',scheduledDate:'2026-12-21',scheduledTime:'09:15',
  });
});
test('uploads, open-ended chatbot and community posting never reach the network', async () => {
  const [fetch, outbound] = fixture();
  const form = new FormData();
  form.append('file', new Blob(['private']), 'example.txt');
  assert.equal((await fetch('/api/prescriptions/upload',{method:'POST',body:form})).status,403);
  assert.equal((await fetch('/api/community/posts',{method:'POST', body:'private'})).status,403);
  assert.match((await (await fetch('/api/chat',{method:'POST',body:JSON.stringify({question:'private'})})).json()).answer, /미리보기/);
  assert.equal(outbound.length,0);
});
