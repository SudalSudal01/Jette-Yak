package com.app.web;

import java.io.IOException;
import java.util.Set;
import java.util.regex.Pattern;
import javax.servlet.*;
import javax.servlet.http.*;

/** Demo branch only: the allowlist expands only as each flow is verified. */
public final class PortfolioDemoFilter implements Filter {
    private static final Set<String> PUBLIC_READS = Set.of(
            "/api/medications/search", "/api/calendar/search-medications");
    private static final Set<String> PRIVATE_READS = Set.of(
            "/api/users/profile", "/api/users/everyday-meds",
            "/api/guides/collection", "/api/guides/collection/dur",
            "/api/users/meal-times", "/api/family/members",
            "/api/notifications", "/api/calendar", "/api/calendar/summary");
    private static final Pattern CATALOG_ITEM = Pattern.compile("/api/guides/medications/DEMO[0-9]{3}");
    private static final Pattern COLLECTION_ITEM = Pattern.compile("/api/guides/collection/[CRP]:[0-9]{1,18}");
    private static final Pattern CALENDAR_ITEM = Pattern.compile("/api/calendar/[0-9-]{1,19}/(toggle|alarm|delete)");

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        if (!"true".equals(System.getenv("JETTE_PORTFOLIO_DEMO"))) {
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
        boolean unauthenticated = (get && (PUBLIC_READS.contains(path) || CATALOG_ITEM.matcher(path).matches()))
                || (method.equals("POST") && path.equals("/api/auth/demo"));
        boolean allowedPrivate = (get && PRIVATE_READS.contains(path))
                || (method.equals("POST") && (Set.of("/api/auth/logout", "/api/users/everyday-meds",
                    "/api/calendar", "/api/calendar/toggle-batch", "/api/users/meal-times").contains(path)
                    || CALENDAR_ITEM.matcher(path).matches()))
                || (method.equals("PATCH") && COLLECTION_ITEM.matcher(path).matches());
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
        chain.doFilter(request, response);
    }
}
