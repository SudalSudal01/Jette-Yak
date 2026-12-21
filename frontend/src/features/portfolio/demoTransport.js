// Keep the team's screens intact. Only this build uses local examples for third-party and personal-data flows.
const labels = { DEMO001: '예시약 파랑', DEMO002: '예시약 노랑' };
const say = message => ({ message, error: message, success: false });
const json = (value, status = 200) => new Response(JSON.stringify(value), {
  status, headers: { 'Content-Type': 'application/json' },
});
const today = () => new Intl.DateTimeFormat('sv-SE', { timeZone: 'Asia/Seoul' }).format(new Date());
const isFixture = id => Object.hasOwn(labels, id);
const catalogItem = id => ({
  itemSeq: id, medicationId: id, itemName: labels[id], entpName: '가상 데이터',
  efficacy: '화면 흐름 확인용 가상 약품으로 실제 의약품이 아닙니다.',
});
const example = { postId: 1, authorName: '가상 작성자', authorId: -20,
  category: 'EXPERIENCE', title: '[예시] 복약 달력에서 완료 표시하기',
  summary: '복약 완료 버튼을 누르면 달력과 오늘의 복약 현황에 반영돼요.',
  content: '이 글은 커뮤니티 화면을 보여 주기 위한 예시예요. 실제 복약 경험이나 복용 안내가 아닙니다.',
  createdAt: '2026-01-01T09:00:00', medicationId: 'DEMO001', medicationName: labels.DEMO001,
  attachments: [], comments: [], commentCount: 0 };
const userProfile = () => {
  try { return JSON.parse(localStorage.getItem('user')) || {}; } catch { return {}; }
};
const approvedQuery = q => ['예시약', ...Object.values(labels)].includes(q);

export function createPortfolioTransport(network, origin = window.location.origin) {
  let helpful = false;
  let prescription = null;
  let mealTimes = {};
  let notificationsRead = false;
  let supplement = null;
  return async (input, init) => {
    const request = input instanceof Request ? input : null;
    const url = new URL(request ? request.url : input, origin);
    if (url.origin !== origin) return json(say('체험판에서는 외부 서비스에 연결하지 않아요.'), 403);
    const path = url.pathname;
    if (!path.startsWith('/api/')) return network(input, init);
    const method = String(init?.method || request?.method || 'GET').toUpperCase();
    const get = method === 'GET';
    const post = method === 'POST';
    const signal = init?.signal || request?.signal;
    signal?.throwIfAborted();
    const params = url.searchParams;
    const me = userProfile();
    const body = () => { try { return JSON.parse(init?.body || '{}'); } catch { return {}; } };
    const send = (endpoint, verb = method, payload) => network(endpoint, {
      method: verb, signal, ...(payload === undefined ? {} : {
        headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(payload),
      }),
    });
    if (post && ['/api/auth/demo', '/api/auth/logout'].includes(path)) {
      const result = await send(path);
      if (result.ok && path.endsWith('/logout')) {
        helpful = notificationsRead = false;
        prescription = supplement = null;
        mealTimes = {};
      }
      return result;
    }
    if (get && ['/api/medications/search', '/api/calendar/search-medications', '/api/community/medications'].includes(path)) {
      const q = (params.get('q') || params.get('keyword') || '').trim();
      const direct = path === '/api/medications/search';
      if (!approvedQuery(q)) return json(direct ? { items: [], page: 1, total: 0, totalPages: 1 } : []);
      const result = await send('/api/medications/search?' + new URLSearchParams({ q, page: '1' }));
      if (direct || !result.ok) return result;
      const data = await result.json();
      return json(data.items.map(item => ({ ...item, medicationId: item.itemSeq })));
    }
    if (get && path === '/api/users/everyday-meds') {
      const response = await send(path);
      if (!response.ok || !supplement) return response;
      return json([...(await response.json()), supplement]);
    }
    if (post && path === '/api/users/everyday-meds') {
      const { medicationId, type, name } = body();
      if (type === 'ROUTINE' || type === 'SUPPLEMENT') {
        if (!['예시 영양제', '예시약 노랑'].includes(name)) return json(say('체험에서는 이름에 “예시 영양제”를 입력해 주세요.'), 400);
        supplement = { source: 'ROUTINE', type: 'ROUTINE', rawId: -31, id: -31, routineId: -31,
          name: '예시 영양제', takeTime: '20:00', notes: '브라우저에서만 보이는 예시', frequency: 1 };
        return json({ success: true });
      }
      if (type !== 'CABINET' || !isFixture(medicationId)) return json(say('체험용 예시약을 선택해 주세요.'), 400);
      return send(path, 'POST', { type: 'CABINET', medicationId });
    }
    if (method === 'DELETE' && path === '/api/users/everyday-meds/routine/-31') {
      supplement = null;
      return json({ success: true });
    }
    if (method === 'DELETE' && /^\/api\/users\/everyday-meds\/cabinet\/\d+$/.test(path)) return send(path);
    if (get && path === '/api/calendar') {
      if (String(params.get('userId')) === '-10') return json([]);
      const date = params.get('date') || today();
      return /^\d{4}-\d{2}-\d{2}$/.test(date) ? send(path + '?date=' + date) : json([]);
    }
    if (get && path === '/api/calendar/summary') {
      const month = params.get('yearMonth') || '';
      const date = today();
      // Only today's single-day schedules can be written in this isolated demo.
      if (String(params.get('userId')) === '-10' || date.slice(0, 7) !== month) return json([]);
      const response = await send('/api/calendar?date=' + date);
      if (!response.ok) return response;
      const items = await response.json();
      return json(items.length ? [{ scheduleDate: date, hasRegular: 1, hasSupplement: 0, hasPrescription: 0 }] : []);
    }
    if (post && path === '/api/calendar') {
      const { medicationId, scheduledDate, scheduledTime, type } = body();
      if (type !== 'regular' || !isFixture(medicationId))
        return json(say('체험판에서는 상시약에서 예시약을 선택해 일정을 저장할 수 있어요.'), 400);
      return send(path, 'POST', { medicationId, scheduledDate, scheduledTime, type });
    }
    if (post && /^\/api\/calendar\/\d+\/toggle$/.test(path)) {
      const { taken, date } = body();
      return send(path, 'POST', { taken: taken === true, date });
    }
    if (post && /^\/api\/calendar\/\d+\/delete$/.test(path)) {
      const date = params.get('date') || today();
      return send(path + '?' + new URLSearchParams({ date, deleteAll: params.get('deleteAll') === 'true' ? 'true' : 'false' }));
    }
    if (post && /^\/api\/calendar\/\d+\/alarm$/.test(path)) {
      const date = params.get('date') || today();
      const newTime = params.get('newTime') || '';
      return send(path + '?' + new URLSearchParams({ date, newTime, alarmEnabled: 'false' }));
    }
    if (get && path === '/api/users/profile') return json({
      userId: me.userId, username: me.username, nickname: '체험 사용자', role: 'USER',
      isAdmin: false, pushEnabled: false, birthdate: null, email: '',
    });
    if (path === '/api/users/meal-times') {
      if (post) {
        const data = body();
        const safe = value => Object.fromEntries(['breakfastTime','lunchTime','dinnerTime','bedtime']
          .filter(k => /^([01]\d|2[0-3]):[0-5]\d$/.test(value?.[k] || '')).map(k => [k, value[k]]));
        mealTimes = { weekday: safe(data.weekday), weekend: safe(data.weekend) };
      }
      return json({ success: true, ...mealTimes });
    }
    if (get && path === '/api/family/members') return json([
      { userId: me.userId, name: '체험 사용자', familyName: '체험 가족', role: 'MEMBER', relation: '본인' },
      { userId: -10, name: '예시 가족', familyName: '체험 가족', role: 'MEMBER', relation: '가족', isVirtual: 'Y' },
    ]);
    if (get && path === '/api/family/invitations') return json([]);
    if (get && path === '/api/prescriptions/list') return json({ prescriptions: prescription && String(params.get('userId')) !== '-10' ? [prescription] : [] });
    if (get && path === '/api/prescriptions/latest') return json(prescription || {});
    if (post && path === '/api/prescriptions/upload' && init?.body instanceof FormData && init.body.get('portfolioExample') === '1') {
      prescription = { prescriptionId: -41, title: '가상 처방전', hospitalName: '예시 의료기관', pharmacyName: '예시 약국',
        createdAt: today(), dispensedDate: today(), prescriptionDate: today(), durationDays: 1, medications: [] };
      return json({ success: true, prescription });
    }
    if (method === 'DELETE' && path === '/api/prescriptions/-41') {
      prescription = null;
      return json({ success: true });
    }
    if (get && path === '/api/guides/collection') {
      const result = await send('/api/users/everyday-meds');
      if (!result.ok) return result;
      const items = (await result.json()).filter(item => isFixture(item.medicationId)).map(item => ({
        ...catalogItem(item.medicationId), registrationId: 'C:' + (item.rawId ?? item.id),
        status: 'STORED', source: 'CABINET', type: 'CABINET',
      }));
      return json({ items });
    }
    if (get && path === '/api/guides/collection/dur') return json({ items: [], reports: [] });
    const itemId = path.match(/^\/api\/guides\/medications\/(DEMO00[12])$/)?.[1];
    if (get && itemId) return json({ medication: catalogItem(itemId), dur: [],
      notice: '가상 데이터라 실제 의약품 정보나 복용 지침은 제공하지 않아요.' });
    if (get && path === '/api/guides/overall') return json({ status: 'NO_ACTIVE_MEDICATIONS' });
    if (get && path === '/api/chat/conversations') return json({ items: [] });
    if (post && path === '/api/chat') return json({
      answer: '포트폴리오 미리보기입니다. 이 답변은 실제 AI가 생성한 것이 아니며 복용 방법이나 의료 상담을 제공하지 않습니다. 예시약을 검색해 제품을 고르는 흐름을 체험할 수 있어요.',
      sources: isFixture(body().itemSeq) ? [catalogItem(body().itemSeq)] : [],
    });
    if (post && path === '/api/chat/catalog') return json({ items: [], total: 0, totalPages: 1,
      answer: '조건 검색 화면의 예시예요. 실제 의약품이나 복용 정보는 검색하지 않아요.' });
    if (get && path === '/api/community/posts') {
      const q = params.get('q') || '';
      const anyCategory = !params.get('category') || params.get('category') === example.category;
      const anyMed = !params.get('medicationId') || params.get('medicationId') === example.medicationId;
      const items = anyCategory && anyMed && (example.title.includes(q) || example.content.includes(q)) ? [{ ...example, helpfulCount: Number(helpful) }] : [];
      return json({ items, page: 1, total: items.length, totalPages: 1 });
    }
    if (get && path === '/api/community/posts/1') return json({ ...example, helpfulByMe: helpful, helpfulCount: Number(helpful) });
    if (post && path === '/api/community/posts/1/helpful') {
      helpful = !helpful;
      return json({ active: helpful, count: Number(helpful) });
    }
    if (get && path === '/api/community/my-posts') return json({ items: [] });
    if (get && path === '/api/notifications') return json({ items: [{
      notificationId: 1, title: '[예시] 복약 알림', content: '실제 발송 없는 알림함 예시입니다.',
      type: 'DEMO', read: notificationsRead, readAt: notificationsRead ? today() : null, createdAt: today(),
    }] });
    if (method === 'PATCH' && ['/api/notifications/read-all', '/api/notifications/1/read'].includes(path)) {
      notificationsRead = true;
      return json({ success: true });
    }
    if (get && path === '/api/push/config') return json({ enabled: false });
    return json(say('공개 체험판에서는 실제 개인정보 입력, 파일 업로드 또는 외부 발송을 지원하지 않아요.'), 403);
  };
}
