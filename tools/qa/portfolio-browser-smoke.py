"""Run against an isolated Spring+fixture database with a same-origin frontend.
Requires Playwright and Chromium. No external services or production data.
"""
import os
from urllib.parse import urlparse
from playwright.sync_api import sync_playwright, expect

base = os.getenv("JETTE_BROWSER_BASE", "http://localhost:4173")
host = urlparse(base).netloc

with sync_playwright() as playwright:
    browser = playwright.chromium.launch(executable_path=os.getenv("CHROMIUM_PATH", "/usr/bin/chromium"), args=["--no-sandbox"])
    mobile = browser.new_context(viewport={"width": 375, "height": 800}, service_workers="block")
    desktop = browser.new_context(viewport={"width": 1360, "height": 880}, service_workers="block")
    for context in (mobile, desktop):
        context.set_default_timeout(20000)
    requests = []
    errors = []
    first = mobile.new_page()
    first.on("request", lambda request: requests.append(request.url))
    first.on("pageerror", lambda error: errors.append(str(error)))
    first.goto(base, wait_until="networkidle")
    expect(first.get_by_role("heading", name="나만의 복약 기록장")).to_be_visible()
    expect(first.locator("input,textarea")).to_have_count(0)
    first.get_by_role("button", name="체험 시작").click()
    expect(first.get_by_role("heading", name="복약 관리 체험")).to_be_visible()
    nav = first.get_by_role("navigation", name="체험 메뉴")

    nav.get_by_role("link", name="약 검색·보관함").click()
    first.get_by_role("button", name="예시약 검색", exact=True).click()
    expect(first.get_by_role("heading", name="검색 결과 2건")).to_be_visible()
    first.get_by_role("listitem").filter(has_text="DEMO001").get_by_role("button", name="보관함에 담기").click()
    expect(first.get_by_role("heading", name="내 보관함 (1)")).to_be_visible()

    nav.get_by_role("link", name="복약 일정").click()
    first.get_by_role("button", name="08:00 파랑 일정 추가").click()
    expect(first.get_by_text("08:00 · 예시약 파랑")).to_be_visible()
    first.get_by_role("button", name="완료로 표시").click()
    expect(first.get_by_role("button", name="완료 취소")).to_be_visible()
    first.reload(wait_until="networkidle")
    expect(first.get_by_role("button", name="완료 취소")).to_be_visible()

    nav.get_by_role("link", name="처방전 OCR").click()
    expect(first.locator("input[type=file]")).to_have_count(0)
    first.get_by_role("button", name="예시 인식 결과 보기").click()
    expect(first.get_by_text("샘플 RX-001 → 예시약 파랑 (DEMO001)")).to_be_visible()

    nav.get_by_role("link", name="가족 관리").click()
    first.get_by_role("button", name="예시 구성원").click()
    expect(first.get_by_text("20:00 · 예시약 노랑 · 기록 완료")).to_be_visible()

    nav.get_by_role("link", name="챗봇").click()
    first.get_by_role("button", name="예시약 파랑을 찾아줘").click()
    expect(first.get_by_role("heading", name="미리 준비한 예시 답변")).to_be_visible()

    nav.get_by_role("link", name="커뮤니티").click()
    first.get_by_role("button", name="글 보기").first.click()
    first.get_by_role("button", name="도움이 됐어요").click()
    expect(first.get_by_role("button", name="도움 표시 취소")).to_have_attribute("aria-pressed", "true")

    nav.get_by_role("link", name="알림").click()
    first.get_by_role("button", name="예시 알림 띄우기").click()
    first.get_by_role("button", name="읽음으로 표시").click()
    expect(first.get_by_text("08:00의 가상 일정이 있어요. 읽음")).to_be_visible()

    second = desktop.new_page()
    second.goto(base + "/guide", wait_until="networkidle")
    second.get_by_role("button", name="체험 시작").click()
    expect(second.get_by_role("heading", name="내 보관함 (0)")).to_be_visible()
    second.get_by_role("navigation", name="체험 메뉴").get_by_role("link", name="복약 일정").click()
    expect(second.get_by_text("아직 저장한 일정이 없어요.")).to_be_visible()

    first.get_by_role("button", name="체험 종료").click()
    expect(first.get_by_role("button", name="체험 시작")).to_be_visible()
    assert not errors, errors
    assert all(urlparse(url).netloc in ("", host) for url in requests), requests
    assert not any("/push/" in url or "/api/chat" in url or "prescriptions" in url for url in requests), requests
    print("Portfolio browser smoke: mobile+desktop, 7 flows, two isolated sessions, persistence, no external requests")
    browser.close()
