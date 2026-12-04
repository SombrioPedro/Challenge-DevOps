const express = require('express');
const cors = require('cors');
const { createMemoryRepo } = require('./repo/memory');
const { createDynamoRepo } = require('./repo/dynamo');
const { metric, requestLogger, errorHandler } = require('./observability');

// Identidade do que está rodando. APP_VERSION e GIT_COMMIT vêm "gravados" na imagem
// Docker (build args); APP_ENV é definido em tempo de execução (local, homolog, prod).
const buildInfo = Object.freeze({
  version: process.env.APP_VERSION || 'dev',
  commit: process.env.GIT_COMMIT || 'local',
  env: process.env.APP_ENV || 'local',
});

const MAX_TITLE = 200;

// Com TABLE_NAME (AWS ou docker compose) usa o DynamoDB; sem ela, memória (testes, `npm start`).
function defaultRepo() {
  const tableName = process.env.TABLE_NAME;
  return tableName
    ? createDynamoRepo({ tableName, endpoint: process.env.DYNAMODB_ENDPOINT })
    : createMemoryRepo();
}

function createApp({ repo = defaultRepo() } = {}) {
  const app = express();
  app.use(requestLogger);
  app.use(cors());
  app.use(express.json());

  app.get('/health', (req, res) =>
    res.json({ status: 'UP', service: 'backend-node', ...buildInfo }),
  );

  app.get('/api/tasks', async (req, res) => res.json(await repo.list()));

  app.post('/api/tasks', async (req, res) => {
    const raw = req.body?.title;
    const title = typeof raw === 'string' ? raw.trim() : '';
    if (!title) return res.status(400).json({ error: 'title is required' });
    if (title.length > MAX_TITLE) {
      return res.status(400).json({ error: `title must have at most ${MAX_TITLE} characters` });
    }
    const task = await repo.create(title);
    metric('TasksCreated');
    res.status(201).json(task);
  });

  app.patch('/api/tasks/:id', async (req, res) => {
    const task = await repo.toggle(req.params.id);
    if (!task) return res.status(404).json({ error: 'not found' });
    if (task.done) metric('TasksCompleted');
    res.json(task);
  });

  app.delete('/api/tasks/:id', async (req, res) => {
    if (!(await repo.remove(req.params.id))) return res.status(404).json({ error: 'not found' });
    res.status(204).end();
  });

  app.use(errorHandler);

  return app;
}

module.exports = { createApp };
