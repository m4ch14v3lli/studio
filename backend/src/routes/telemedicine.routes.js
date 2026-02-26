const express = require('express');
const { authenticate, authorize } = require('../middleware/auth');
const { withTransaction } = require('../config/db');
const { createTelemedicineSession } = require('../services/telemedicine.service');
const { createNotification } = require('../services/notification.service');

const router = express.Router();

// Create a telemedicine session for an appointment
router.post(
  '/sessions',
  authenticate,
  authorize('doctor', 'nurse'),
  async (req, res, next) => {
    try {
      const { appointmentId } = req.body;
      if (!appointmentId) {
        return res.status(400).json({ message: 'appointmentId is required' });
      }

      const sessionRecord = await withTransaction(async (client) => {
        const apptRes = await client.query(
          'SELECT * FROM appointments WHERE id = $1 AND doctor_id = $2',
          [appointmentId, req.user.id]
        );
        if (apptRes.rows.length === 0) {
          const error = new Error('Appointment not found');
          error.status = 404;
          throw error;
        }

        const appointment = apptRes.rows[0];
        if (appointment.status !== 'accepted') {
          const error = new Error('Telemedicine session is only allowed for accepted appointments');
          error.status = 400;
          throw error;
        }

        // Prevent duplicate sessions per appointment
        const existing = await client.query(
          'SELECT * FROM telemedicine_sessions WHERE appointment_id = $1 LIMIT 1',
          [appointmentId]
        );
        if (existing.rows.length > 0) {
          const error = new Error('Telemedicine session already exists for this appointment');
          error.status = 409;
          throw error;
        }

        const session = await createTelemedicineSession({
          appointmentId,
          doctorId: appointment.doctor_id,
          patientId: appointment.patient_id
        });

        const insertRes = await client.query(
          `INSERT INTO telemedicine_sessions (appointment_id, doctor_id, patient_id, provider, room_id, join_url_doctor, join_url_patient)
           VALUES ($1, $2, $3, $4, $5, $6, $7)
           RETURNING *`,
          [
            appointmentId,
            appointment.doctor_id,
            appointment.patient_id,
            session.provider,
            session.roomId,
            session.joinUrlDoctor,
            session.joinUrlPatient
          ]
        );
        const record = insertRes.rows[0];

        await createNotification(client, {
          userId: appointment.patient_id,
          title: 'Telemedicine session ready',
          body: 'Your telemedicine session is ready. Use the provided link to join.',
          type: 'telemedicine',
          data: {
            appointmentId: appointment.id,
            sessionId: record.id,
            joinUrlPatient: record.join_url_patient
          }
        });

        return record;
      });

      return res.status(201).json(sessionRecord);
    } catch (err) {
      return next(err);
    }
  }
);

// Patient/Doctor: get session by appointment
router.get(
  '/sessions/:appointmentId',
  authenticate,
  async (req, res, next) => {
    try {
      const result = await query(
        `SELECT * FROM telemedicine_sessions
         WHERE appointment_id = $1`,
        [req.params.appointmentId]
      );
      if (result.rows.length === 0) {
        return res.status(404).json({ message: 'Session not found' });
      }
      const session = result.rows[0];
      if (![session.doctor_id, session.patient_id].includes(req.user.id)) {
        return res.status(403).json({ message: 'Forbidden' });
      }
      return res.json(session);
    } catch (err) {
      return next(err);
    }
  }
);

module.exports = router;

