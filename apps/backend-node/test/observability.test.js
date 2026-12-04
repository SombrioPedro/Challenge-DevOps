const { test } = require('node:test');
const assert = require('node:assert');
const { emfLine } = require('../src/observability');

// O CloudWatch só transforma a linha em métrica se o formato EMF estiver exato.
test('emfLine gera uma métrica EMF válida', () => {
  process.env.APP_ENV = 'homolog';
  const line = emfLine('TasksCreated', 1, 'Count', 1700000000000);

  assert.strictEqual(line._aws.Timestamp, 1700000000000);
  const [def] = line._aws.CloudWatchMetrics;
  assert.strictEqual(def.Namespace, 'PedrosTasks');
  assert.deepStrictEqual(def.Dimensions, [['Env']]);
  assert.deepStrictEqual(def.Metrics, [{ Name: 'TasksCreated', Unit: 'Count' }]);
  // Cada dimensão e cada métrica declaradas precisam existir como campo na raiz.
  assert.strictEqual(line.Env, 'homolog');
  assert.strictEqual(line.TasksCreated, 1);
});

test('JSON inválido no corpo vira 400 com requestId, não 500', async () => {
  process.env.LOG_LEVEL = 'silent';
  const { createApp } = require('../src/app');
  const server = createApp().listen(0);
  try {
    const res = await fetch(`http://localhost:${server.address().port}/api/tasks`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: '{ quebrado',
    });
    assert.strictEqual(res.status, 400);
    assert.ok((await res.json()).requestId);
  } finally {
    server.close();
  }
});
