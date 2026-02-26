const express = require('express');
const { authenticate } = require('../middleware/auth');
const { withTransaction } = require('../config/db');
const { initiateMpesaPayment } = require('../services/mpesa.service');
const { createNotification } = require('../services/notification.service');

const router = express.Router();

// Create payment (Mpesa / card / insurance)
router.post('/', authenticate, async (req, res, next) => {
  try {
    const { appointmentId, pharmacyOrderId, amount, method, metadata } = req.body;

    if (!amount || Number.isNaN(Number(amount)) || Number(amount) <= 0) {
      return res.status(400).json({ message: 'A positive amount is required' });
    }
    const allowedMethods = ['mpesa', 'card', 'insurance'];
    if (!method || !allowedMethods.includes(method)) {
      return res.status(400).json({
        message: `Invalid method. Allowed: ${allowedMethods.join(', ')}`
      });
    }
    if (!appointmentId && !pharmacyOrderId) {
      return res.status(400).json({
        message: 'Either appointmentId or pharmacyOrderId must be provided'
      });
    }
    if (method === 'mpesa' && !(metadata && metadata.phoneNumber)) {
      return res.status(400).json({
        message: 'Mpesa payments require metadata.phoneNumber'
      });
    }

    const { payment, external } = await withTransaction(async (client) => {
      let externalResp;
      if (method === 'mpesa') {
        externalResp = await initiateMpesaPayment({
          phoneNumber: metadata.phoneNumber,
          amount,
          reference: `APPT-${appointmentId || pharmacyOrderId || 'N/A'}`
        });
      }

      const insertRes = await client.query(
        `INSERT INTO payments (user_id, appointment_id, pharmacy_order_id, amount, method, status, external_reference)
         VALUES ($1, $2, $3, $4, $5, 'pending', $6)
         RETURNING *`,
        [
          req.user.id,
          appointmentId || null,
          pharmacyOrderId || null,
          amount,
          method,
          externalResp?.transactionId || null
        ]
      );

      let finalPayment = insertRes.rows[0];

      // Mock behaviour: mark Mpesa payments as completed immediately.
      if (method === 'mpesa') {
        const updateRes = await client.query(
          `UPDATE payments
           SET status = 'completed'
           WHERE id = $1
           RETURNING *`,
          [finalPayment.id]
        );
        finalPayment = updateRes.rows[0];
      }

      await createNotification(client, {
        userId: req.user.id,
        title: 'Payment successful',
        body: `Your payment of ${amount} via ${method} was processed.`,
        type: 'payment',
        data: {
          paymentId: finalPayment.id,
          appointmentId: appointmentId || null,
          pharmacyOrderId: pharmacyOrderId || null,
          method
        }
      });

      return { payment: finalPayment, external: externalResp };
    });

    return res.status(201).json({
      payment,
      external
    });
  } catch (err) {
    return next(err);
  }
});

// Get current user's payments
router.get('/me', authenticate, async (req, res, next) => {
  try {
    const result = await query(
      `SELECT * FROM payments
       WHERE user_id = $1
       ORDER BY created_at DESC`,
      [req.user.id]
    );
    return res.json(result.rows);
  } catch (err) {
    return next(err);
  }
});

module.exports = router;

