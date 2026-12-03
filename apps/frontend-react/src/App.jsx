import { useEffect, useState } from 'react';
import { getHealth, listTasks, addTask, toggleTask, removeTask } from './api.js';

export default function App() {
  const [tasks, setTasks] = useState([]);
  const [title, setTitle] = useState('');
  const [online, setOnline] = useState(true);
  const [build, setBuild] = useState(null);

  const load = () =>
    listTasks()
      .then((data) => {
        setTasks(data);
        setOnline(true);
      })
      .catch(() => setOnline(false));

  useEffect(() => {
    load();
    getHealth()
      .then(setBuild)
      .catch(() => setOnline(false));
  }, []);

  const submit = async (e) => {
    e.preventDefault();
    if (!title.trim()) return;
    await addTask(title);
    setTitle('');
    load();
  };

  const done = tasks.filter((t) => t.done).length;

  return (
    <main className="app">
      <header className="header">
        <h1>
          Tarefas <span className="stack-tag">React</span>
        </h1>
        <span
          className={`badge ${online ? '' : 'offline'}`}
          title={build ? `commit ${build.commit}` : undefined}
        >
          <span className="dot" />{' '}
          {build ? `v${build.version} · ${build.env}` : online ? 'conectando…' : 'API indisponível'}
        </span>
      </header>

      <section className="card">
        {!online && <div className="error">Não foi possível acessar a API.</div>}

        <form className="form" onSubmit={submit}>
          <input
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            placeholder="O que precisa ser feito?"
          />
          <button className="btn">Adicionar</button>
        </form>

        {tasks.length === 0 ? (
          <div className="empty">
            <span className="emoji">📝</span>Nenhuma tarefa por aqui.
          </div>
        ) : (
          <ul className="list">
            {tasks.map((t) => (
              <li className="item" key={t.id}>
                <button
                  className={`check ${t.done ? 'done' : ''}`}
                  onClick={() => toggleTask(t.id).then(load)}
                >
                  {t.done && '✓'}
                </button>
                <span
                  className={`title ${t.done ? 'done' : ''}`}
                  onClick={() => toggleTask(t.id).then(load)}
                >
                  {t.title}
                </span>
                <button
                  className="remove"
                  title="Remover"
                  onClick={() => removeTask(t.id).then(load)}
                >
                  ×
                </button>
              </li>
            ))}
          </ul>
        )}

        <div className="footer">
          <span>
            {tasks.length} {tasks.length === 1 ? 'tarefa' : 'tarefas'}
          </span>
          <span>
            {done} concluída{done === 1 ? '' : 's'}
          </span>
        </div>
      </section>
    </main>
  );
}
