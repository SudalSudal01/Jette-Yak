import java.io.IOException;
import java.net.CookieManager;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.time.LocalDate;
import java.time.ZoneId;

/** Synthetic smoke check against the local Tomcat port. Logs no response bodies or IDs. */
public final class SpringSmoke {
    private static final String LOCAL = "http://127.0.0.1:8080";
    private static final String PUBLIC_ORIGIN = "https://jette-yak-portfolio-demo.onrender.com";
    private static final String SEARCH = "/api/medications/search?q=%EC%98%88%EC%8B%9C%EC%95%BD";
    private static final String CABINET = "/api/users/everyday-meds";
    private static final String PRODUCT = "DEMO001";
    private static final String NAME = "예시약 파랑";
    private static final String DATE = LocalDate.now(ZoneId.of("Asia/Seoul")).toString();
    private static String step = "startup";
    private static int status;

    private static HttpClient session() {
        return HttpClient.newBuilder().cookieHandler(new CookieManager())
                .connectTimeout(Duration.ofSeconds(3)).build();
    }

    private static HttpResponse<String> call(HttpClient client, String path, String json, String origin)
            throws IOException, InterruptedException {
        var request = HttpRequest.newBuilder(URI.create(LOCAL + path)).timeout(Duration.ofSeconds(25));
        if (origin != null) request.header("Origin", origin);
        if (json == null) request.GET();
        else if (json.isEmpty()) request.POST(HttpRequest.BodyPublishers.noBody());
        else request.header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(json));
        var result = client.send(request.build(), HttpResponse.BodyHandlers.ofString());
        status = result.statusCode();
        return result;
    }

    private static String expect(HttpResponse<String> result, int code) {
        if (result.statusCode() != code) throw new IllegalStateException();
        return result.body();
    }

    private static void need(boolean check) {
        if (!check) throw new IllegalStateException();
    }

    public static void main(String[] args) {
        System.out.println("JETTE_SPRING_SMOKE_STARTED");
        try {
            var a = session();
            var b = session();
            boolean ready = false;
            for (int attempt = 0; attempt < 165; ++attempt) {
                try {
                    var response = call(a, CABINET, null, null);
                    if (response.statusCode() == 401) {
                        ready = true;
                        break;
                    }
                } catch (IOException ignored) {
                    // Tomcat may not have started listening yet.
                }
                Thread.sleep(1_000);
            }
            need(ready);
            step = "unauthenticated";
            expect(call(b, CABINET, null, null), 401);
            step = "cross_origin_denied";
            expect(call(b, "/api/auth/demo", "", "https://example.invalid"), 403);
            step = "guest";
            expect(call(a, "/api/auth/demo", "", PUBLIC_ORIGIN), 200);
            step = "oracle_catalog";
            String catalog = expect(call(a, SEARCH, null, null), 200);
            need(catalog.contains(PRODUCT) && catalog.contains("DEMO002"));
            step = "cabinet_write";
            expect(call(a, CABINET, "{\"type\":\"CABINET\",\"medicationId\":\"DEMO001\"}", PUBLIC_ORIGIN), 200);
            step = "cabinet_read";
            String cabinet = expect(call(a, CABINET, null, null), 200);
            need(cabinet.contains(PRODUCT) || cabinet.contains(NAME));
            step = "schedule_write";
            expect(call(a, "/api/calendar", "{\"type\":\"regular\",\"medicationId\":\"DEMO001\",\"scheduledDate\":\""
                    + DATE + "\"}", PUBLIC_ORIGIN), 201);
            step = "schedule_read";
            String calendar = expect(call(a, "/api/calendar?date=" + DATE, null, null), 200);
            need(calendar.contains(PRODUCT) || calendar.contains(NAME));
            step = "guest_isolation";
            expect(call(b, "/api/auth/demo", "", PUBLIC_ORIGIN), 200);
            need("[]".equals(expect(call(b, "/api/calendar?date=" + DATE, null, null), 200).strip()));
            String otherCabinet = expect(call(b, CABINET, null, null), 200);
            need(!otherCabinet.contains(PRODUCT) && !otherCabinet.contains(NAME));
            step = "logout";
            expect(call(a, "/api/auth/logout", "", PUBLIC_ORIGIN), 200);
            expect(call(a, CABINET, null, null), 401);
            expect(call(b, "/api/auth/logout", "", PUBLIC_ORIGIN), 200);
            System.out.println("JETTE_SPRING_SMOKE_OK");
        } catch (Exception ex) {
            System.out.println("JETTE_SPRING_SMOKE_FAILED step=" + step + " status=" + status + " kind="
                    + ex.getClass().getSimpleName());
            System.exit(1);
        }
    }
}
