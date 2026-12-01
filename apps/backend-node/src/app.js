const express = require('express');
const cors = require('cors');

// Identidade do que está rodando. APP_VERSION e GIT_COMMIT vêm "gravados" na imagem
// Docker (build args); APP_ENV é definido em tempo de execução (local, homolog, prod).
const buildInfo = Object.freeze({
  version: process.env.APP_VERSION || 'dev',
  commit: process.env.GIT_COMMIT || 'local',
  env: process.env.APP_ENV || 'local',
});

function createApp() {
  const app = express();
  app.use(cors());
  app.use(express.json());

  let tasks = [];
  let nextId = 1;

  app.get('/health', (req, res) =>
    res.json({ status: 'UP', service: 'backend-node', ...buildInfo }),
  );

  app.get('/api/tasks', (req, res) => res.json(tasks));

  app.post('/api/tasks', (req, res) => {
    const title = ((req.body && req.body.title) || '').trim();
    if (!title) return res.status(400).json({ error: 'title is required' });
    const task = { id: nextId++, title, done: false };
    tasks.push(task);
    res.status(201).json(task);
  });

  app.patch('/api/tasks/:id', (req, res) => {
    const task = tasks.find((t) => t.id === Number(req.params.id));
    if (!task) return res.status(404).json({ error: 'not found' });
    task.done = !task.done;
    res.json(task);
  });

  app.delete('/api/tasks/:id', (req, res) => {
    const before = tasks.length;
    tasks = tasks.filter((t) => t.id !== Number(req.params.id));
    if (tasks.length === before) return res.status(404).json({ error: 'not found' });
    res.status(204).end();
  });

  return app;
}

module.exports = { createApp };
