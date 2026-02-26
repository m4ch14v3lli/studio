const express = require('express');
const { authenticate, authorize } = require('../middleware/auth');
const { query } = require('../config/db');

const router = express.Router();

// Patient: create review for doctor/hospital/pharmacy
router.post('/', authenticate, authorize('patient'), async (req, res, next) => {
  try {
    const { targetId, targetType, rating, comment } = req.body;
    const result = await query(
      `INSERT INTO reviews (user_id, target_id, target_type, rating, comment)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING *`,
      [req.user.id, targetId, targetType, rating, comment || null]
    );
    return res.status(201).json(result.rows[0]);
  } catch (err) {
    return next(err);
  }
});

// Public: list reviews by target
router.get('/target/:type/:id', async (req, res, next) => {
  try {
    const { type, id } = req.params;
    const result = await query(
      `SELECT r.*, u.name as author_name
       FROM reviews r
       LEFT JOIN users u ON u.id = r.user_id
       WHERE r.target_type = $1 AND r.target_id = $2
       ORDER BY r.created_at DESC`,
      [type, id]
    );
    return res.json(result.rows);
  } catch (err) {
    return next(err);
  }
});

module.exports = router;

