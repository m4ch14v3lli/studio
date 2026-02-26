## Camoda Health System

Camoda Health is a healthcare booking platform similar to Booking.com, supporting patients, doctors, nurses, hospitals, pharmacies, and admins.

This repo contains:

- `backend/` Node.js + Express REST API with Postgres
- `database/` Postgres schema
- `frontend/` Flutter mobile app (iOS/Android)
- `docs/` Documentation

---

### Backend Setup (Node.js + Express)

- **Requirements**: Node 18+, Postgres 14+

1. Install dependencies:

   ```bash
   cd backend
   npm install
   ```

2. Create `.env` in `backend/`:

   ```bash
   PORT=4000
   DATABASE_URL=postgres://user:password@localhost:5432/camoda_health
   DB_SSL=false
   JWT_SECRET=super-secret-jwt-key
   ```

3. Create database and schema:

   ```bash
   createdb camoda_health   # or use psql / GUI
   psql camoda_health < ../database/schema.sql
   ```

4. Run the API:

   ```bash
   npm run dev
   ```

5. Key endpoints (base `/api`):

- `POST /auth/register` – register users (patient/doctor/nurse/admin/hospital/pharmacy)
- `POST /auth/login` – returns JWT + user
- `GET /users/search` – search doctors/nurses/hospitals/pharmacies
- `GET /hospitals` / `GET /pharmacies` – public search + filters
- `POST /appointments` – patient booking
- `GET /appointments/me` – patient appointments
- `GET /appointments/schedule` – doctor/nurse schedule
- `POST /prescriptions` – create prescription
- `GET /prescriptions/me` – patient prescriptions
- `POST /reviews` / `GET /reviews/target/:type/:id` – ratings
- `POST /payments` / `GET /payments/me` – payments (Mpesa/card/insurance placeholder)
- `POST /insurance/me` / `POST /insurance/me/verify` – insurance + verification placeholder
- `POST /telemedicine/sessions` / `GET /telemedicine/sessions/:appointmentId` – telemedicine sessions (Twilio/WebRTC placeholder)

Use the `Authorization: Bearer <token>` header for protected routes.

---

### Payments (Mpesa) Integration

The backend includes `src/services/mpesa.service.js` with a mocked `initiateMpesaPayment` function. To integrate real Mpesa:

- **Configure credentials**: Safaricom Mpesa shortcode, passkey, callback URL, and environment in `.env`.
- **Implement STK Push / C2B**: Replace the TODO logic in `mpesa.service.js` with real HTTP calls to the Mpesa API.
- **Handle callbacks**: Expose a callback endpoint in Express to update `payments.status` to `successful` or `failed`.

---

### Insurance Integration

`src/services/insurance.service.js` exposes `verifyCoverage`, currently mocked to always approve at 80% coverage.

To connect to a real insurer:

- Add environment variables for insurer API base URL, keys, and secrets.
- Implement REST calls in `verifyCoverage` and map responses to `{ covered, coveragePercentage }`.
- Update payment flows to use insurer responses when `method = 'insurance'`.

---

### Telemedicine (WebRTC / Twilio) Integration

`src/services/telemedicine.service.js` provides `createTelemedicineSession`, currently returning placeholder join URLs and a fake room ID.

To use Twilio Programmable Video or WebRTC:

- Add Twilio credentials or your own signaling server config to `.env`.
- Replace `createTelemedicineSession` to call the external API and store the real `roomId` and join URLs in `telemedicine_sessions`.
- On the mobile app, use appropriate Flutter plugins (`flutter_webrtc`, `twilio_programmable_video`, etc.) to join the video room using the data from `/telemedicine/sessions/:appointmentId`.

---

### Frontend Setup (Flutter)

- **Requirements**: Flutter SDK 3.3+, Android Studio/Xcode for emulators.

1. Install dependencies:

   ```bash
   cd frontend
   flutter pub get
   ```

2. Ensure the backend is running on `http://localhost:4000`.

3. Run the app:

   ```bash
   flutter run
   ```

4. Role-based dashboards:

- Patients: search & filter, bookings, prescriptions, payments.
- Doctors/Nurses: schedule management, appointments, telemedicine entry points.
- Hospitals: services, staff schedules, appointments.
- Pharmacies: medicines, prescription orders, delivery tracking.
- Admins: manage users and providers, view high-level analytics placeholders.

The Flutter code focuses on structure and navigation; you can progressively wire each tab to the corresponding REST endpoints in the backend using `ApiClient`.

---

### Security & Best Practices

- JWT-based authentication with role-based authorization middleware.
- Central error handler for consistent API responses.
- Basic validation via `express-validator` on critical endpoints.
- Recommended to:
  - Enable HTTPS/SSL in production.
  - Use environment variables for all secrets and provider keys.
  - Add rate limiting and request logging middleware.

