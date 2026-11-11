# Vehicle Service API

Production-ready Spring Boot REST API for vehicle service records, packaged as a container image, deployed on AWS (EC2 + RDS PostgreSQL) behind a DevSecOps CI/CD pipeline.

## Tech stack

| Layer | Technology |
|---|---|
| Runtime | Java 17, Spring Boot 4.1.2 |
| Persistence | Spring Data JPA + Hibernate, PostgreSQL |
| Database (local / test) | PostgreSQL 18 / H2 (in-memory, tests) |
| Observability | Spring Boot Actuator (`/actuator/health`) |
| Packaging | Multi-stage Dockerfile, non-root runtime user |
| CI/CD | GitHub Actions, SonarQube Cloud, Trivy, Amazon ECR |

## API endpoints

| Method | Path | Description |
|---|---|---|
| POST | `/api/vehicles` | Create a vehicle service record |
| GET | `/api/vehicles` | List all records |
| GET | `/api/vehicles/{id}` | Get one record |
| PUT | `/api/vehicles/{id}` | Update a record |
| DELETE | `/api/vehicles/{id}` | Delete a record |
| GET | `/actuator/health` | Health probe (includes DB status) |

## Configuration

All configuration is supplied through environment variables (no credentials in source):

| Variable | Default (local) | Description |
|---|---|---|
| `DB_URL` | `jdbc:postgresql://localhost:5432/vehicle_service_db` | JDBC URL. On AWS append `?sslmode=require` |
| `DB_USERNAME` | `postgres` | Database user |
| `DB_PASSWORD` | `postgres` | Database password |

## Run locally

```bash
# tests (uses in-memory H2, no database required)
./mvnw clean verify

# run against local PostgreSQL
DB_PASSWORD=<your-password> ./mvnw spring-boot:run

curl http://localhost:8080/actuator/health
```

## Run with Docker

```bash
docker build -t vehicle-service-api:local .
docker run -p 8080:8080 \
  -e DB_URL="jdbc:postgresql://host.docker.internal:5432/vehicle_service_db" \
  -e DB_USERNAME=postgres \
  -e DB_PASSWORD=<your-password> \
  vehicle-service-api:local
```

The container runs as the unprivileged `app` user (see `Dockerfile`).

## Pipeline

`.github/workflows/devsecops.yml` runs on every push to `main`:

1. `mvn clean verify` — build + unit tests (JaCoCo coverage report)
2. SonarQube Cloud scan — quality gate must pass
3. Docker image build tagged with the commit SHA
4. Trivy scan — fails on unhandled CRITICAL vulnerabilities
5. Push the validated image to Amazon ECR
