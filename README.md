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

## Deployment (EC2 Docker host)

The pipeline delivers an immutable image (commit SHA tag) to ECR; deployment is a
controlled manual step on the EC2 instance:

```bash
aws ecr get-login-password --region ap-southeast-2 \
  | docker login --username AWS --password-stdin <ACCOUNT_ID>.dkr.ecr.ap-southeast-2.amazonaws.com

docker pull <ACCOUNT_ID>.dkr.ecr.ap-southeast-2.amazonaws.com/vehicle-service-api:<SHA>

docker run -d --name vehicle-api --restart unless-stopped -p 8080:8080 \
  -e DB_URL="jdbc:postgresql://<RDS_ENDPOINT>:5432/vehicle_service_db?sslmode=require" \
  -e DB_USERNAME=postgres \
  -e DB_PASSWORD=<password> \
  <ACCOUNT_ID>.dkr.ecr.ap-southeast-2.amazonaws.com/vehicle-service-api:<SHA>
```

The EC2 instance has no static AWS credentials: it uses the IAM role
`vehicle-ec2-ecr-read` (instance profile, `AmazonEC2ContainerRegistryReadOnly`).

## FinOps — cost control and teardown

- Zero-spend guardrails: AWS Budgets ($1 monthly + zero-spend), MFA on root,
  Free-plan account (no card charges), region pinned to `ap-southeast-2`.
- The environment is built, verified and then destroyed: compute and storage are the
  only chargeable layers (see the FinOps section of the report).
- `scripts/teardown.sh` removes every chargeable resource (EC2, RDS, orphan EBS,
  ECR images). The zero-cost network layer (VPC, subnets, IGW, route tables,
  security groups) is kept so the stack can be rebuilt for the live demo:

```bash
AWS_REGION=ap-southeast-2 ./scripts/teardown.sh

# wipe the network layer too
DELETE_NETWORK=true AWS_REGION=ap-southeast-2 ./scripts/teardown.sh
```
