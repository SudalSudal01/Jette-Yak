import java.sql.DriverManager;
import java.sql.SQLException;
import java.util.Locale;

/** Read-only probe for the isolated portfolio database. Never logs secret values. */
public final class OraclePreflight {
    private static final String SQL =
        "select sys_context('USERENV','CURRENT_SCHEMA'), " +
        "(select count(*) from medications where medication_id in ('DEMO001','DEMO002')), " +
        "(select count(*) from demo_guest_quota where quota_id=1) from dual";

    public static void main(String[] args) {
        String url = System.getenv("JDBC_URL");
        String user = System.getenv("JDBC_USERNAME");
        String password = System.getenv("JDBC_PASSWORD");
        String lower = url == null ? "" : url.toLowerCase(Locale.ROOT);
        if (!lower.startsWith("jdbc:oracle:thin:@(description=")
                || !lower.contains("(protocol=tcps)")
                || !lower.contains("(host=adb.ap-tokyo-1.oraclecloud.com)")
                || !lower.matches(".*\\(service_name=[a-z0-9]+_jettedemo_low\\.adb\\.oraclecloud\\.com\\).*")
                || !lower.contains("(ssl_server_dn_match=yes)")
                || !"JETTE_DEMO".equals(user) || password == null || password.isEmpty()) {
            System.out.println("JETTE_ORACLE_PREFLIGHT_MISSING_CONFIG");
            System.exit(2);
        }
        DriverManager.setLoginTimeout(12);
        try (var connection = DriverManager.getConnection(url, user, password);
             var statement = connection.createStatement()) {
            statement.setQueryTimeout(5);
            try (var rows = statement.executeQuery(SQL)) {
                if (!rows.next() || !"JETTE_DEMO".equals(rows.getString(1))
                        || rows.getInt(2) != 2 || rows.getInt(3) != 1) {
                    System.out.println("JETTE_ORACLE_PREFLIGHT_UNEXPECTED_FIXTURES");
                    System.exit(3);
                }
            }
            System.out.println("JETTE_ORACLE_PREFLIGHT_OK");
        } catch (SQLException ex) {
            System.out.println("JETTE_ORACLE_PREFLIGHT_FAILED code=" + ex.getErrorCode());
            System.exit(4);
        }
    }
}
