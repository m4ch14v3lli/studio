const express = require('express');
const { authenticate } = require('../middleware/auth');
const { query } = require('../config/db');

const router = express.Router();

// Get notifications for the current user
router.get('/me', authenticate, async (req, res, next) => {
  try {
    const result = await query(
      `SELECT *
       FROM notifications
       WHERE user_id = $1
       ORDER BY created_at DESC`,
      [req.user.id]
    );
    return res.json(result.rows);
  } catch (err) {
    return next(err);
  }
});

// Mark a notification as read
router.patch('/:id/read', authenticate, async (req, res, next) => {
  try {
    const result = await query(
      `UPDATE notifications
       SET is_read = true
       WHERE id = $1 AND user_id = $2
       RETURNING *`,
      [req.params.id, req.user.id]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ message: 'Notification not found' });
    }
    return res.json(result.rows[0]);
  } catch (err) {
    return next(err);
  }
});

module.exports = router;

