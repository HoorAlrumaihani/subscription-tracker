# Subscription Tracker API

![Node.js](https://img.shields.io/badge/Node.js-22-339933?logo=nodedotjs&logoColor=white)
![Express](https://img.shields.io/badge/Express-4-000000?logo=express&logoColor=white)
![MongoDB](https://img.shields.io/badge/MongoDB-7-47A248?logo=mongodb&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)

REST API for managing subscriptions, built with Node.js, Express, and MongoDB.
JWT auth, renewal email reminders (Upstash Workflow), and bot/rate-limit protection (Arcjet).

## Quick start (Docker)

1. Create `.env.docker.local` in the project root. Write values **without quotes**, and use the container name as the database host:

   ```
   PORT=5500
   NODE_ENV=development
   DB_URI=mongodb://dbMongo:27017/subscription-tracker
   JWT_SECRET=your_jwt_secret
   JWT_EXPIRES_IN=1d
   ARCJET_KEY=your_arcjet_key
   QSTASH_URL=your_qstash_url
   QSTASH_TOKEN=your_qstash_token
   EMAIL_PASSWORD=your_email_app_password
   ```

2. Run:

   ```bash
   docker compose up -d
   ```

That's it. The API runs on `http://localhost:5500`.

## How the Docker setup works

- **Two containers:** `myApp` (the API) and `dbMongo` (MongoDB 7), on a private network. Only the API publishes a port.
- **Replica set, set up automatically:** sign-up uses MongoDB transactions, which need a replica set. The health check creates it on first run.
- **Startup order:** the app starts only after the database is ready to accept writes (`depends_on` with `service_healthy`).
- **Persistent data:** a named volume on `/data/db`.
- **Auto restart:** `restart: unless-stopped` brings containers back after a server reboot.
- **Multi-stage build:** the final image is distroless, with no shell and no npm. 19% smaller on disk, 22% smaller compressed.

Tested on a fresh clone with an empty volume.

## Project structure

```
subscription-tracker/
├── Dockerfile          # Multi-stage build
├── compose.yaml        # App + MongoDB, health check, volume
├── app.js              # Express entry point
├── config/             # Env, Arcjet, Nodemailer, Upstash
├── controllers/        # Auth, users, subscriptions, workflows
├── database/           # MongoDB connection
├── middlewares/        # Auth, Arcjet, error handling
├── models/             # User, Subscription
├── routes/             # API routes
└── utils/              # Email template and sender
```

## API

Base URL: `/api/v1`

| Method | Endpoint | Auth |
|---|---|---|
| POST | `/auth/sign-up`, `/auth/sign-in`, `/auth/sign-out` | |
| GET | `/users`, `/users/:id` | `/:id` only |
| GET, POST | `/subscription` | POST only |
| GET, PUT, DELETE | `/subscription/:id` | |
| GET | `/subscription/users/:id` | ✅ |
| PUT | `/subscription/:id/cancel` | |
| POST | `/workflows/subscription/reminder` | |

Protected routes need an `Authorization: Bearer TOKEN` header.

## Lessons learned

1. **Transactions need a replica set.** A plain Mongo container is standalone, so I run it with `--replSet rs0`.
2. **`--env-file` keeps quotes.** Unlike dotenv, so env values must have no quotes.
3. **Containers lose their data.** A named volume on `/data/db` keeps it.
4. **File names must be exact.** A `.evn` typo almost pushed my secrets, so I check `git status` before every commit.
5. **Arcjet blocks curl.** It detects the User-Agent, so I test with `curl -A "Mozilla/5.0"`.
6. **Containers started together.** The app found no primary and exited, so it now waits for a health check.
7. **"Up" is not "ready".** A ping health check passed before the primary existed, so it now checks `isWritablePrimary`.
