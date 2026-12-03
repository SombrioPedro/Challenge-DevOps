const { randomUUID } = require('node:crypto');

// Repositório em memória: usado nos testes e quando não há TABLE_NAME.
// Os dados somem ao reiniciar; o Map mantém a ordem de criação.
function createMemoryRepo() {
  const tasks = new Map();

  return {
    async list() {
      return [...tasks.values()];
    },

    async create(title) {
      const task = { id: randomUUID(), title, done: false, createdAt: new Date().toISOString() };
      tasks.set(task.id, task);
      return task;
    },

    async toggle(id) {
      const task = tasks.get(id);
      if (!task) return null;
      task.done = !task.done;
      return task;
    },

    async remove(id) {
      return tasks.delete(id);
    },
  };
}

module.exports = { createMemoryRepo };
