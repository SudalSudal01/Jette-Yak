FROM node:24-bookworm-slim AS frontend
WORKDIR /app
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY frontend/ ./
RUN VITE_PORTFOLIO_DEMO=true npm run build

FROM maven:3.9-eclipse-temurin-21 AS backend
WORKDIR /app
COPY backend/pom.xml ./
COPY backend/src ./src
RUN mvn -B -DskipTests package \
    && mkdir /tmp/jette-war \
    && cd /tmp/jette-war \
    && set -- /app/target/*.war && test "$#" -eq 1 && test -f "$1" && jar -xf "$1"
COPY deploy/render/SpringSmoke.java deploy/render/OraclePreflight.java /tmp/
RUN javac -encoding UTF-8 -d /tmp/jette-smoke /tmp/SpringSmoke.java /tmp/OraclePreflight.java

FROM caddy:2-alpine AS proxy

FROM tomcat:9.0-jdk21-temurin
WORKDIR /usr/local/tomcat
COPY --from=proxy /usr/bin/caddy /usr/local/bin/caddy
COPY --from=frontend /app/dist/ /srv/jette-yak/
COPY --from=backend /tmp/jette-war/ /usr/local/tomcat/webapps/ROOT/
COPY --from=backend /root/.m2/repository/com/oracle/database/jdbc/ojdbc10/19.21.0.0/ojdbc10-19.21.0.0.jar /opt/jette/ojdbc.jar
COPY --from=backend /tmp/jette-smoke/ /opt/jette/smoke/
COPY deploy/render/Caddyfile /etc/caddy/Caddyfile
COPY deploy/render/start.sh /usr/local/bin/jette-start
RUN sed -i 's/<Connector port="8080"/<Connector address="127.0.0.1" port="8080"/' conf/server.xml \
    && grep -q '<Connector address="127.0.0.1" port="8080"' conf/server.xml \
    && sed -i '/<\/Context>/i\    <CookieProcessor sameSiteCookies="strict" />' conf/context.xml \
    && sed -i '/<\/Host>/i\        <Valve className="org.apache.catalina.valves.ErrorReportValve" showReport="false" showServerInfo="false" />' conf/server.xml \
    && chmod 755 /usr/local/bin/jette-start
ENV PORT=10000 TZ=Asia/Seoul
EXPOSE 10000
ENTRYPOINT ["/usr/local/bin/jette-start"]
