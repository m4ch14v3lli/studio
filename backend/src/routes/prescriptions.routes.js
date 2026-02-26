const express = require('express');
const { authenticate, authorize } = require('../middleware/auth');
const { query } = require('../config/db');

const router = express.Router();

// Doctor/Nurse: create prescription
router.post('/', authenticate, authorize('doctor', 'nurse'), async (req, res, next) => {
  try {
    const { appointmentId, patientId, medicineList, dosage, date } = req.body;
    const result = await query(
      `INSERT INTO prescriptions (appointment_id, patient_id, doctor_id, medicine_list, dosage, date)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING *`,
      [appointmentId, patientId, req.user.id, medicineList, dosage, date]
    );
    return res.status(201).json(result.rows[0]);
  } catch (err) {
    return next(err);
  }
});

// Patient: view own prescriptions
router.get('/me', authenticate, authorize('patient'), async (req, res, next) => {
  try {
    const result = await query(
      `SELECT p.*, u.name as doctor_name
       FROM prescriptions p
       LEFT JOIN users u ON u.id = p.doctor_id
       WHERE p.patient_id = $1
       ORDER BY date DESC`,
      [req.user.id]
    );
    return res.json(result.rows);
  } catch (err) {
    return next(err);
  }
});

module.exports = router;

