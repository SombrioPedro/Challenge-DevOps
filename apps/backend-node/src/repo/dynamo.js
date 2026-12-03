const { randomUUID } = require('node:crypto');
const { DynamoDBClient } = require('@aws-sdk/client-dynamodb');
const {
  DynamoDBDocumentClient,
  ScanCommand,
  PutCommand,
  GetCommand,
  UpdateCommand,
  DeleteCommand,
} = require('@aws-sdk/lib-dynamodb');

// Repositório no DynamoDB. Na AWS a região e as credenciais vêm da própria Lambda;
// localmente, `endpoint` aponta para o DynamoDB Local.
function createDynamoRepo({ tableName, endpoint }) {
  const db = DynamoDBDocumentClient.from(new DynamoDBClient(endpoint ? { endpoint } : {}));

  return {
    async list() {
      // shortcut: Scan lê a tabela inteira; com milhares de tarefas (ou login por usuário), trocar por Query com índice.
      const items = [];
      let ExclusiveStartKey;
      do {
        const page = await db.send(new ScanCommand({ TableName: tableName, ExclusiveStartKey }));
        items.push(...page.Items);
        ExclusiveStartKey = page.LastEvaluatedKey;
      } while (ExclusiveStartKey);
      // Scan não garante ordem; o front espera a ordem de criação.
      return items.sort((a, b) => a.createdAt.localeCompare(b.createdAt));
    },

    async create(title) {
      const task = { id: randomUUID(), title, done: false, createdAt: new Date().toISOString() };
      await db.send(new PutCommand({ TableName: tableName, Item: task }));
      return task;
    },

    async toggle(id) {
      // DynamoDB não tem "NOT" no UpdateExpression: lê o valor e grava o oposto só se
      // ninguém mudou no meio (escrita condicional). Em caso de corrida, tenta de novo.
      for (let attempt = 0; attempt < 3; attempt++) {
        const { Item } = await db.send(new GetCommand({ TableName: tableName, Key: { id } }));
        if (!Item) return null;
        try {
          const { Attributes } = await db.send(
            new UpdateCommand({
              TableName: tableName,
              Key: { id },
              UpdateExpression: 'SET done = :new',
              ConditionExpression: 'done = :old',
              ExpressionAttributeValues: { ':new': !Item.done, ':old': Item.done },
              ReturnValues: 'ALL_NEW',
            }),
          );
          return Attributes;
        } catch (err) {
          if (err.name !== 'ConditionalCheckFailedException') throw err;
        }
      }
      throw new Error(`toggle: conflito persistente na tarefa ${id}`);
    },

    async remove(id) {
      const { Attributes } = await db.send(
        new DeleteCommand({ TableName: tableName, Key: { id }, ReturnValues: 'ALL_OLD' }),
      );
      return Boolean(Attributes);
    },
  };
}

module.exports = { createDynamoRepo };
