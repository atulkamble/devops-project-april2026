const express = require('express');
const router = express.Router();
const db = require('../config/db');

// GET /api/items - List all items
router.get('/items', async (req, res) => {
  try {
    const result = await db.query('SELECT * FROM items ORDER BY created_at DESC LIMIT 100');
    res.json({ data: result.rows, count: result.rowCount });
  } catch (err) {
    console.error('Error fetching items:', err.message);
    res.status(500).json({ error: 'Failed to fetch items' });
  }
});

// GET /api/items/:id - Get single item
router.get('/items/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const result = await db.query('SELECT * FROM items WHERE id = $1', [id]);
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Item not found' });
    }
    res.json({ data: result.rows[0] });
  } catch (err) {
    console.error('Error fetching item:', err.message);
    res.status(500).json({ error: 'Failed to fetch item' });
  }
});

// POST /api/items - Create item
router.post('/items', async (req, res) => {
  try {
    const { name, description } = req.body;
    if (!name) {
      return res.status(400).json({ error: 'Name is required' });
    }
    const result = await db.query(
      'INSERT INTO items (name, description) VALUES ($1, $2) RETURNING *',
      [name, description || '']
    );
    res.status(201).json({ data: result.rows[0] });
  } catch (err) {
    console.error('Error creating item:', err.message);
    res.status(500).json({ error: 'Failed to create item' });
  }
});

// DELETE /api/items/:id - Delete item
router.delete('/items/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const result = await db.query('DELETE FROM items WHERE id = $1 RETURNING *', [id]);
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Item not found' });
    }
    res.json({ message: 'Item deleted', data: result.rows[0] });
  } catch (err) {
    console.error('Error deleting item:', err.message);
    res.status(500).json({ error: 'Failed to delete item' });
  }
});

// GET /api/status - System status
router.get('/status', async (req, res) => {
  try {
    const dbResult = await db.query('SELECT NOW() as current_time');
    res.json({
      app: 'running',
      database: 'connected',
      db_time: dbResult.rows[0].current_time,
      memory: process.memoryUsage(),
      uptime: process.uptime()
    });
  } catch (err) {
    res.json({
      app: 'running',
      database: 'disconnected',
      error: err.message
    });
  }
});

module.exports = router;
