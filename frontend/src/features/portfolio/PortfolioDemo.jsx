import { useCallback, useEffect, useRef, useState } from 'react';
import { Navigate, NavLink, Route, Routes, useLocation, useNavigate } from 'react-router-dom';
import logo from '../../assets/logo.png';
import './PortfolioDemo.css';

const catalog = { DEMO001: '예시약 파랑', DEMO002: '예시약 노랑' };
const sections = [
  ['/', '홈'], ['/guide', '약 검색·보관함'], ['/calendar', '복약 일정'],
  ['/medication/register', '처방전 OCR'], ['/family', '가족 관리'],
  ['/chat', '챗봇'], ['/community', '커뮤니티'], ['/notifications', '알림'],
];
const today = () => new Intl.DateTimeFormat('sv-SE', {
  timeZone: 'Asia/Seoul', year: 'numeric', month: '2-digit', day: '2-digit',
}).format(new Date());
const chatExamples = [
  ['예시약 파랑을 찾아줘', '예시약 파랑 (DEMO001)과 일치하는 가상 품목을 확인했어요. 약 검색 화면에서 같은 품목을 찾을 수 있어요.'],
  ['실제 복용법도 알려줘?', '아니요. 체험판의 약과 성분은 모두 가상이며, 복용법이나 건강 조언을 제공하지 않아요.'],
  ['아무 이름이나 입력하면?', '원본 서비스는 질문에 나온 품목을 확인한 뒤 결과를 보여줘요. 체험판에서는 개인정보 보호를 위해 준비된 질문만 선택할 수 있어요.'],
];
const communityItems = [
  { id: 'schedule', label: '일정 관리', title: '예시 일정을 어떻게 확인하나요?', copy: '복약 일정에서 날짜와 시간을 확인하고, 완료 버튼으로 상태를 바꿔 볼 수 있어요.' },
  { id: 'family', label: '가족 관리', title: '가족 화면은 어떻게 보이나요?', copy: '가족 관리의 가상 보호자와 구성원 카드를 눌러 두 사람의 예시 일정을 비교할 수 있어요.' },
];
const people = {
  guardian: { name: '예시 보호자', detail: '08:00 · 예시약 파랑 · 기록 대기' },
  member: { name: '예시 구성원', detail: '20:00 · 예시약 노랑 · 기록 완료' },
};

class DemoResponseError extends Error {
  constructor(status) {
    super(status === 401 ? '체험 세션이 만료됐어요. 다시 시작해 주세요.'
      : status === 429 ? '지금은 체험 신청이 가득 찼어요.'
        : '아직 요청을 완료하지 못했어요. 잠시 후 다시 시도해 주세요.');
    this.status = status;
  }
}
async function request(path, { method = 'GET', body, signal } = {}) {
  const result = await fetch(path, {
    method, credentials: 'same-origin', cache: 'no-store', signal,
    ...(body ? { headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) } : {}),
  });
  if (!result.ok) throw new DemoResponseError(result.status);
  return result.headers.get('content-type')?.includes('application/json') ? result.json() : null;
}

function Panel({ title, mode, intro, children }) {
  return <section className="jd-card" aria-labelledby="jd-page-title">
    <span className="jd-chip">{mode}</span>
    <h1 id="jd-page-title">{title}</h1>
    <p className="jd-muted">{intro}</p>
    {children}
  </section>;
}
function Action({ children, onClick, disabled = false, pressed }) {
  return <button type="button" className="jd-button" onClick={onClick} disabled={disabled} aria-pressed={pressed}>{children}</button>;
}

export default function PortfolioDemo() {
  const [auth, setAuth] = useState('checking');
  const [feedback, setFeedback] = useState('');
  const [busy, setBusy] = useState(false);
  const lock = useRef(false);
  const [saved, setSaved] = useState([]);
  const [schedule, setSchedule] = useState([]);
  const [results, setResults] = useState(null);
  const [familyPerson, setFamilyPerson] = useState(null);
  const [chat, setChat] = useState(null);
  const [ocr, setOcr] = useState(false);
  const [post, setPost] = useState(null);
  const [helpful, setHelpful] = useState({});
  const [notice, setNotice] = useState('idle');
  const navigate = useNavigate();
  const { pathname } = useLocation();

  const reload = useCallback(async (signal) => {
    const [meds, records] = await Promise.all([
      request('/api/users/everyday-meds', { signal }),
      request('/api/calendar?date=' + today(), { signal }),
    ]);
    if (signal?.aborted) return;
    setSaved(Array.isArray(meds) ? meds : []);
    setSchedule(Array.isArray(records) ? records : []);
  }, []);

  useEffect(() => {
    const controller = new AbortController();
    reload(controller.signal).then(() => {
      if (!controller.signal.aborted) setAuth('in');
    }).catch(problem => {
      if (controller.signal.aborted) return;
      if (problem.status !== 401) setFeedback(problem.message);
      setAuth('out');
    });
    return () => controller.abort();
  }, [reload]);

  const act = async (fn) => {
    if (lock.current) return;
    lock.current = true;
    setBusy(true);
    setFeedback('');
    try { await fn(); }
    catch (error) {
      setFeedback(error instanceof DemoResponseError ? error.message : '서버에 접속하지 못했어요. 잠시 후 다시 시도해 주세요.');
      if (error.status === 401) { setAuth('out'); setSaved([]); setSchedule([]); setResults(null); setChat(null); setOcr(false); setFamilyPerson(null); setPost(null); setHelpful({}); setNotice('idle'); }
    } finally { lock.current = false; setBusy(false); }
  };
  const begin = () => act(async () => {
    await request('/api/auth/demo', { method: 'POST' });
    await reload();
    setAuth('in');
    if (pathname === '/login') navigate('/', { replace: true });
  });
  const end = () => act(async () => {
    await request('/api/auth/logout', { method: 'POST' });
    setAuth('out'); setSaved([]); setSchedule([]); setResults(null); setChat(null); setOcr(false); setFamilyPerson(null); setPost(null); setHelpful({}); setNotice('idle');
    navigate('/', { replace: true });
  });
  const search = (keyword) => act(async () => {
    const payload = await request('/api/medications/search?q=' + encodeURIComponent(keyword));
    setResults(payload?.items?.filter(row => Object.hasOwn(catalog, row.itemSeq)) ?? []);
  });
  const save = (medicationId) => act(async () => {
    await request('/api/users/everyday-meds', { method: 'POST', body: { medicationId, type: 'CABINET' } });
    await reload();
    setFeedback(catalog[medicationId] + '을 보관함에 저장했어요.');
  });
  const addSchedule = (medicationId) => act(async () => {
    await request('/api/calendar', { method: 'POST', body: { medicationId, type: 'regular', scheduledDate: today(), scheduledTime: medicationId === 'DEMO001' ? '08:00' : '20:00' } });
    await reload();
    setFeedback('가상 복약 일정을 저장했어요.');
  });
  const toggle = (row) => act(async () => {
    await request('/api/calendar/' + row.scheduleId + '/toggle', {
      method: 'POST', body: { date: today(), taken: !row.takenAt },
    });
    await reload();
    setFeedback(row.takenAt ? '완료 표시를 취소했어요.' : '가상 복약 일정을 완료로 표시했어요.');
  });

  return <div className="jd-shell">
    <header className="jd-header">
      <div className="jd-header-inner">
        <NavLink to="/" className="jd-brand"><img src={logo} alt="" /><span>제때약 <small>포트폴리오 데모</small></span></NavLink>
        {auth === 'in' && <Action onClick={end} disabled={busy}>체험 종료</Action>}
      </div>
    </header>
    <main className="jd-main">
      <aside className="jd-banner" aria-label="체험판 안내">모든 약과 기록은 가상입니다. 실제 복용 지침을 제공하지 않으며, 개인정보나 처방전을 받지 않습니다.</aside>
      {auth === 'checking' && <p role="status">체험 서버에 연결하는 중이에요. 무료 서버의 첫 연결은 잠시 걸릴 수 있어요.</p>}
      {auth === 'out' && <Panel title="나만의 복약 기록장" mode="회원가입 없는 체험" intro="가상 약을 검색해 보관하고, 복약 일정을 저장하고 완료 표시해 보세요.">
        <p>약 검색·보관함·복약 일정은 Spring과 데모 데이터베이스에 연결됩니다. 처방전 읽기, 가족, 챗봇, 커뮤니티, 알림은 미리 준비한 예시를 화면에서 체험할 수 있어요.</p>
        <Action onClick={begin} disabled={busy}>{busy ? '체험 세션 준비 중…' : '체험 시작'}</Action>
      </Panel>}
      {auth === 'in' && <>
        <nav className="jd-nav" aria-label="체험 메뉴">{sections.map(([to, label]) => <NavLink key={to} to={to} end={to === '/'} onClick={() => setFeedback('')}>{label}</NavLink>)}</nav>
        <Routes>
          <Route path="/" element={<Panel title="복약 관리 체험" mode="포트폴리오 데모" intro="실제 데이터베이스에 저장하는 기능과 미리 준비한 예시를 구분해 둘러볼 수 있어요.">
            <div className="jd-grid">{sections.slice(1).map(([to, label], i) => <NavLink className="jd-tile" to={to} key={to}><span>{label}</span><small>{i < 2 ? 'DB 연동' : '예시 체험'}</small></NavLink>)}</div>
          </Panel>} />
          <Route path="/guide" element={<Panel title="약 검색·보관함" mode="DB 연동" intro="미리 만들어 둔 가상 약을 서버에서 찾아 내 체험 보관함에 저장해 보세요.">
            <div className="jd-actions">{['예시약', '예시약 파랑', '예시약 노랑'].map(keyword => <Action key={keyword} onClick={() => search(keyword)} disabled={busy}>{keyword} 검색</Action>)}</div>
            {results !== null && <div className="jd-box"><h2>검색 결과 {results.length}건</h2>{results.length === 0 && <p>찾은 예시약이 없어요.</p>}
              <ul className="jd-list">{results.map(row => <li key={row.itemSeq}><div><span>{catalog[row.itemSeq]}</span><small>{row.itemSeq} · 가상 품목</small></div>
                <Action onClick={() => save(row.itemSeq)} disabled={busy || saved.some(med => med.medicationId === row.itemSeq)}>{saved.some(med => med.medicationId === row.itemSeq) ? '보관 중' : '보관함에 담기'}</Action></li>)}</ul></div>}
            <div className="jd-box"><h2>내 보관함 ({saved.length})</h2>{saved.length === 0 ? <p>아직 저장한 약이 없어요.</p> : <ul className="jd-list">{saved.map(row => <li key={row.id}><span>{catalog[row.medicationId]}</span><small>서버에 저장됨</small></li>)}</ul>}</div>
          </Panel>} />
          <Route path="/calendar" element={<Panel title="복약 일정" mode="DB 연동" intro={'가상 일정의 저장과 완료 표시를 체험해 보세요. 기준 날짜: ' + today() + ' (한국 시간)'}>
            <div className="jd-actions"><Action onClick={() => addSchedule('DEMO001')} disabled={busy}>08:00 파랑 일정 추가</Action><Action onClick={() => addSchedule('DEMO002')} disabled={busy}>20:00 노랑 일정 추가</Action></div>
            <div className="jd-box"><h2>오늘의 체험 기록</h2>{schedule.length === 0 ? <p>아직 저장한 일정이 없어요.</p> :
              <ul className="jd-list">{schedule.map(row => <li key={row.scheduleId}><div><span>{row.time} · {catalog[row.medicationId]}</span><small>{row.takenAt ? '완료' : '대기'}</small></div>
                <Action onClick={() => toggle(row)} disabled={busy} pressed={!!row.takenAt}>{row.takenAt ? '완료 취소' : '완료로 표시'}</Action></li>)}</ul>}</div>
            <p>실제 알림을 보내지 않습니다. <NavLink to="/notifications">복약 알림 예시</NavLink></p>
          </Panel>} />
          <Route path="/medication/register" element={<Panel title="처방전 OCR" mode="예시 체험 · 파일 업로드 없음" intro="제공된 가상 문서로 인식 결과를 확인해 보세요. 실제 OCR이나 AI 요청을 보내지 않습니다.">
            <div className="jd-paper" aria-label="가상 처방전 예시"><small>샘플 RX-001 · 가상 문서</small><p>데모 품목: 예시약 파랑</p><p>품목 식별자: DEMO001</p></div>
            <Action onClick={() => setOcr(true)}>예시 인식 결과 보기</Action>
            {ocr && <div className="jd-box" role="status"><h2>인식 결과 예시</h2><p>샘플 RX-001 → 예시약 파랑 (DEMO001)</p><Action onClick={() => save('DEMO001')} disabled={busy || saved.some(med => med.medicationId === 'DEMO001')}>{saved.some(med => med.medicationId === 'DEMO001') ? '이미 보관 중' : '예시약만 보관함에 담기'}</Action></div>}
          </Panel>} />
          <Route path="/family" element={<Panel title="가족 약 관리" mode="예시 체험 · 실제 연결 없음" intro="두 가상 구성원의 오늘 기록을 번갈아 확인해 보세요. 초대나 관리 권한 변경은 발생하지 않습니다.">
            <div className="jd-actions">{Object.entries(people).map(([id, p]) => <Action key={id} onClick={() => setFamilyPerson(id)} pressed={familyPerson === id}>{p.name}</Action>)}</div>
            {familyPerson && <div className="jd-box" role="status"><h2>{people[familyPerson].name}의 예시</h2><p>{people[familyPerson].detail}</p></div>}
          </Panel>} />
          <Route path="/chat" element={<Panel title="복약 챗봇" mode="예시 체험 · 미리 작성된 답변" intro="질문을 하나 선택하면 예시 답변을 볼 수 있어요. 외부 AI에 메시지를 전송하지 않습니다.">
            <div className="jd-actions">{chatExamples.map(([question], i) => <Action key={question} pressed={chat === i} onClick={() => setChat(i)}>{question}</Action>)}</div>
            {chat !== null && <div className="jd-box" role="status"><h2>미리 준비한 예시 답변</h2><p>{chatExamples[chat][1]}</p></div>}
          </Panel>} />
          <Route path="/community" element={<Panel title="커뮤니티" mode="예시 체험 · 게시·공유 없음" intro="가상 게시글을 열어 보고 도움 표시를 눌러 보세요. 다른 방문자에겐 표시되지 않습니다.">
            <ul className="jd-list">{communityItems.map(item => <li key={item.id}><div><span>{item.title}</span><small>{item.label} · 가상 글</small></div><Action onClick={() => setPost(item.id)} pressed={post === item.id}>글 보기</Action></li>)}</ul>
            {post && <div className="jd-box"><h2>가상 게시글</h2><p>{communityItems.find(item => item.id === post).copy}</p><Action onClick={() => setHelpful(v => ({ ...v, [post]: !v[post] }))} pressed={!!helpful[post]}>{helpful[post] ? '도움 표시 취소' : '도움이 됐어요'}</Action></div>}
          </Panel>} />
          <Route path="/notifications" element={<Panel title="복약 알림" mode="예시 체험 · 브라우저 푸시 없음" intro="알림이 화면에 어떻게 표시되는지 확인해 보세요. 실제 알림 수신 허용을 요청하지 않습니다.">
            <Action onClick={() => setNotice('unread')}>예시 알림 띄우기</Action>
            {notice !== 'idle' && <div className="jd-box" role="status"><h2>제때약 · 예시 복약 알림</h2><p>08:00의 가상 일정이 있어요. {notice === 'read' ? '읽음' : '읽지 않음'}</p>
              {notice === 'unread' && <Action onClick={() => setNotice('read')}>읽음으로 표시</Action>}</div>}
          </Panel>} />
          <Route path="/mypage" element={<Panel title="내 체험 계정" mode="익명 세션" intro="보관함과 일정은 체험 세션마다 분리됩니다. 실제 프로필·이메일 설정은 제공하지 않아요.">
            <Action onClick={end} disabled={busy}>체험 종료</Action>
          </Panel>} />
          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </>}
      {feedback && <p className="jd-feedback" role="status">{feedback}</p>}
    </main>
    <footer className="jd-footer">제때약 · 포트폴리오용 가상 데이터 데모</footer>
  </div>;
}
