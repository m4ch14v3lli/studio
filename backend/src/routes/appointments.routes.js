const express = require('express');
const { authenticate, authorize } = require('../middleware/auth');
const { withTransaction } = require('../config/db');
const { createNotification } = require('../services/notification.service');

const router = express.Router();

// Patient: create booking
router.post('/', authenticate, authorize('patient'), async (req, res, next) => {
  try {
    const { doctorId, hospitalId, date, time } = req.body;

    if (!doctorId || !date || !time) {
      return res.status(400).json({ message: 'doctorId, date and time are required' });
    }

    const appointment = await withTransaction(async (client) => {
      // Validate doctor
      const doctorRes = await client.query(
        'SELECT id, role FROM users WHERE id = $1',
        [doctorId]
      );
      if (doctorRes.rows.length === 0) {
        const error = new Error('Doctor not found');
        error.status = 400;
        throw error;
      }
      if (doctorRes.rows[0].role !== 'doctor') {
        const error = new Error('Selected user is not a doctor');
        error.status = 400;
        throw error;
      }

      // Prevent double booking for same doctor/date/time (excluding cancelled/rejected)
      const clash = await client.query(
        `SELECT 1
         FROM appointments
         WHERE doctor_id = $1
           AND date = $2
           AND time = $3
           AND status IN ('pending', 'accepted', 'completed')
         LIMIT 1`,
        [doctorId, date, time]
      );
      if (clash.rows.length > 0) {
        const error = new Error('Doctor is already booked for this date and time');
        error.status = 409;
        throw error;
      }

      const apptRes = await client.query(
        `INSERT INTO appointments (patient_id, doctor_id, hospital_id, date, time, status)
         VALUES ($1, $2, $3, $4, $5, 'pending')
         RETURNING *`,
        [req.user.id, doctorId, hospitalId || null, date, time]
      );
      const appt = apptRes.rows[0];

      await createNotification(client, {
        userId: doctorId,
        title: 'New appointment request',
        body: `New appointment on ${date} at ${time}`,
        type: 'appointment_created',
        data: {
          appointmentId: appt.id,
          patientId: req.user.id
        }
      });

      return appt;
    });

    return res.status(201).json(appointment);
  } catch (err) {
    return next(err);
  }
});

// Doctor/Nurse: accept/reject appointment
router.patch(
  '/:id/status',
  authenticate,
  authorize('doctor', 'nurse'),
  async (req, res, next) => {
    try {
      const { status } = req.body; // accepted, rejected, completed, cancelled
      const allowedStatuses = ['accepted', 'rejected', 'completed', 'cancelled'];
      if (!status || !allowedStatuses.includes(status)) {
        return res.status(400).json({
          message: `Invalid status. Allowed: ${allowedStatuses.join(', ')}`
        });
      }

      const updatedAppointment = await withTransaction(async (client) => {
        const apptRes = await client.query(
          'SELECT * FROM appointments WHERE id = $1 AND doctor_id = $2',
          [req.params.id, req.user.id]
        );
        if (apptRes.rows.length === 0) {
          const error = new Error('Appointment not found');
          error.status = 404;
          throw error;
        }
        const appointment = apptRes.rows[0];

        const updateRes = await client.query(
          `UPDATE appointments
           SET status = $1, updated_at = NOW()
           WHERE id = $2
           RETURNING *`,
          [status, req.params.id]
        );
        const updated = updateRes.rows[0];

        if (status === 'accepted' || status === 'rejected') {
          const title = status === 'accepted'
            ? 'Appointment accepted'
            : 'Appointment rejected';

          await createNotification(client, {
            userId: appointment.patient_id,
            title,
            body: `Your appointment on ${appointment.date} at ${appointment.time} was ${status}.`,
            type: 'appointment_status',
            data: {
              appointmentId: appointment.id,
              status
            }
          });
        }

        return updated;
      });

      return res.json(updatedAppointment);
    } catch (err) {
      return next(err);
    }
  }
);

// Patient: list own appointments
router.get('/me', authenticate, authorize('patient'), async (req, res, next) => {
  try {
    const result = await query(
      `SELECT a.*, u.name as doctor_name, h.name as hospital_name
       FROM appointments a
       LEFT JOIN users u ON u.id = a.doctor_id
       LEFT JOIN hospitals h ON h.id = a.hospital_id
       WHERE a.patient_id = $1
       ORDER BY date DESC, time DESC`,
      [req.user.id]
    );
    return res.json(result.rows);
  } catch (err) {
    return next(err);
  }
});

// Doctor/Nurse: own schedule
router.get('/schedule', authenticate, authorize('doctor', 'nurse'), async (req, res, next) => {
  try {
    const result = await query(
      `SELECT a.*, u.name as patient_name, h.name as hospital_name
       FROM appointments a
       LEFT JOIN users u ON u.id = a.patient_id
       LEFT JOIN hospitals h ON h.id = a.hospital_id
       WHERE a.doctor_id = $1
       ORDER BY date DESC, time DESC`,
      [req.user.id]
    );
    return res.json(result.rows);
  } catch (err) {
    return next(err);
  }
});

module.exports = router;

