package com.app.web;

import java.io.IOException;
import java.util.Set;
import java.util.regex.Pattern;
import com.app.service.PortfolioFixtures;
import javax.servlet.*;
import javax.servlet.http.*;

/** Demo branch only: the allowlist expands only as each flow is verified. */
public final class PortfolioDemoFilter implements Filter {
    private static final Set<String> PRIVATE_READS = Set.of(
            "/api/medications/search", "/api/users/everyday-meds", "/api/calendar");
    private static final Set<String> PRIVATE_WRITES = Set.of(
            "/api/auth/logout", "/api/users/everyday-meds", "/api/calendar");
    private static final Pattern CALENDAR_ACTION = Pattern.compile("/api/calendar/[1-9][0-9]{0,17}/(toggle|delete|alarm)");
    private static final Pattern CABINET_DELETE = Pattern.compile("/api/users/everyday-meds/cabinet/[1-9][0-9]{0,17}");

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        if (!PortfolioFixtures.enabled()) {
            chain.doFilter(request, response);
            return;
        }
        HttpServletRequest req = (HttpServletRequest) request;
        HttpServletResponse res = (HttpServletResponse) response;
        String path = req.getServletPath();
        String method = req.getMethod();
        boolean get = method.equals("GET");
        String expected = System.getenv("JETTE_DEMO_ORIGIN");
        if (expected == null || expected.isBlank()) expected = System.getenv("RENDER_EXTERNAL_URL");
        String supplied = req.getHeader("Origin");
        boolean otherOrigin = supplied != null && !supplied.equals(expected);
        boolean writeWithoutOrigin = !get && (supplied == null || expected == null);
        res.setHeader("Cache-Control", "no-store");
        if (otherOrigin || writeWithoutOrigin || "cross-site".equalsIgnoreCase(req.getHeader("Sec-Fetch-Site"))) {
            res.sendError(403);
            return;
        }
        // Reject path parameters; their routing can differ between the proxy and servlet.
        if (req.getRequestURI().contains(";") || req.getPathInfo() != null) {
            res.sendError(404);
            return;
        }
        boolean unauthenticated = method.equals("POST") && path.equals("/api/auth/demo");
        boolean allowedPrivate = (get && PRIVATE_READS.contains(path))
                || (method.equals("POST") && (PRIVATE_WRITES.contains(path) || CALENDAR_ACTION.matcher(path).matches()))
                || (method.equals("DELETE") && CABINET_DELETE.matcher(path).matches());
        if (!unauthenticated && !allowedPrivate) {
            res.setStatus(404);
            res.setContentType("application/json;charset=UTF-8");
            res.getWriter().write("{\"message\":\"이 경로는 포트폴리오 체험판에서 열려 있지 않습니다.\"}");
            return;
        }
        if (allowedPrivate) {
            var session = req.getSession(false);
            if (session == null || session.getAttribute("portfolioGuest") == null) {
                res.sendError(401);
                return;
            }
        }
        if (get && path.equals("/api/medications/search")
                && (!PortfolioFixtures.allowedSearch(req.getParameter("q"))
                    || (req.getParameter("page") != null && !"1".equals(req.getParameter("page"))))) {
            res.sendError(400);
            return;
        }
        if (get && path.equals("/api/calendar")
                && req.getParameter("date") != null && !validDate(req.getParameter("date"))) {
            res.sendError(400);
            return;
        }
        if (method.equals("POST") && CALENDAR_ACTION.matcher(path).matches() && !path.endsWith("/toggle")
                && (!PortfolioFixtures.today().equals(req.getParameter("date"))
                    || (req.getParameter("deleteAll") != null && !"false".equals(req.getParameter("deleteAll")))
                    || (path.endsWith("/alarm") && (!"false".equals(req.getParameter("alarmEnabled"))
                        || !PortfolioFixtures.validTime(req.getParameter("newTime")))))) {
            res.sendError(400);
            return;
        }
        chain.doFilter(request, response);
    }

    private static boolean validDate(String value) {
        if (!value.matches("[0-9]{4}-[0-9]{2}-[0-9]{2}")) return false;
        try { java.time.LocalDate.parse(value); return true; }
        catch (java.time.DateTimeException invalid) { return false; }
    }
}
