# ---------- Stage 1: build ----------
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /app

# Dependencies first (better layer caching)
COPY pom.xml .
RUN mvn -B -q dependency:resolve

# Compile & package
COPY src ./src
RUN mvn -B -q clean package -Dmaven.test.skip=true

# ---------- Stage 2: runtime ----------
FROM eclipse-temurin:17-jre-alpine

# Run as an unprivileged, non-root user
RUN addgroup -S app && adduser -S -G app app

WORKDIR /app
COPY --from=build /app/target/*.jar app.jar

USER app

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=40s --retries=3 \
  CMD wget -qO- http://localhost:8080/actuator/health || exit 1

ENTRYPOINT ["java", "-jar", "/app/app.jar"]
