const express = require('express');
const { authenticate } = require('../middleware/auth');
const { query } = require('../config/db');
const { verifyCoverage } = require('../services/insurance.service');

const router = express.Router();

// Save or update user's insurance
router.post('/me', authenticate, async (req, res, next) => {
  try {
    const { providerName, policyNumber, coverageDetails } = req.body;
    const existing = await query(
      'SELECT id FROM insurance WHERE user_id = $1 AND policy_number = $2',
      [req.user.id, policyNumber]
    );

    let result;
    if (existing.rows.length > 0) {
      result = await query(
        `UPDATE insurance
         SET provider_name = $1, coverage_details = $2
         WHERE id = $3
         RETURNING *`,
        [providerName, coverageDetails || null, existing.rows[0].id]
      );
    } else {
      result = await query(
        `INSERT INTO insurance (provider_name, policy_number, user_id, coverage_details)
         VALUES ($1, $2, $3, $4)
         RETURNING *`,
        [providerName, policyNumber, req.user.id, coverageDetails || null]
      );
    }

    return res.json(result.rows[0]);
  } catch (err) {
    return next(err);
  }
});

// Verify coverage for an amount
router.post('/me/verify', authenticate, async (req, res, next) => {
  try {
    const { amount } = req.body;
    const ins = await query(
      'SELECT * FROM insurance WHERE user_id = $1 ORDER BY created_at DESC LIMIT 1',
      [req.user.id]
    );
    if (ins.rows.length === 0) {
      return res.status(404).json({ message: 'No insurance on file' });
    }
    const policy = ins.rows[0];
    const verification = await verifyCoverage({
      userId: req.user.id,
      providerName: policy.provider_name,
      policyNumber: policy.policy_number,
      amount
    });
    return res.json({ policy, verification });
  } catch (err) {
    return next(err);
  }
});

module.exports = router;

