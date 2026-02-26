require('dotenv').config();
const express = require('express');
const cors = require('cors');

const { errorHandler } = require('./utils/errorHandler');
const authRoutes = require('./routes/auth.routes');
const userRoutes = require('./routes/users.routes');
const hospitalRoutes = require('./routes/hospitals.routes');
const pharmacyRoutes = require('./routes/pharmacies.routes');
const appointmentRoutes = require('./routes/appointments.routes');
const prescriptionRoutes = require('./routes/prescriptions.routes');
const reviewRoutes = require('./routes/reviews.routes');
const paymentRoutes = require('./routes/payments.routes');
const insuranceRoutes = require('./routes/insurance.routes');
const telemedicineRoutes = require('./routes/telemedicine.routes');
const notificationRoutes = require('./routes/notifications.routes');

const app = express();

app.use(cors());
app.use(express.json());

app.get('/', (req, res) => {
  res.json({ status: 'ok', message: 'Camoda Health API' });
});

app.use('/api/auth', authRoutes);
app.use('/api/users', userRoutes);
app.use('/api/hospitals', hospitalRoutes);
app.use('/api/pharmacies', pharmacyRoutes);
app.use('/api/appointments', appointmentRoutes);
app.use('/api/prescriptions', prescriptionRoutes);
app.use('/api/reviews', reviewRoutes);
app.use('/api/payments', paymentRoutes);
app.use('/api/insurance', insuranceRoutes);
app.use('/api/telemedicine', telemedicineRoutes);
app.use('/api/notifications', notificationRoutes);

app.use(errorHandler);

const PORT = process.env.PORT || 4000;

app.listen(PORT, () => {
  // eslint-disable-next-line no-console
  console.log(`Camoda Health API running on port ${PORT}`);
});

