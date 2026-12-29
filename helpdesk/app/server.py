"""Servidor local do Help Desk SQL. Uso: python app/server.py"""
import json
import sqlite3
import sys
import webbrowser
from contextlib import closing
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
BANCO = RAIZ / "database" / "helpdesk.db"
PORTA = 8000
ARQUIVOS = {
    "/": ("index.html", "text/html"),
    "/css/style.css": ("css/style.css", "text/css"),
    "/js/app.js": ("js/app.js", "text/javascript"),
}


def conectar():
    con = sqlite3.connect(BANCO)
    con.row_factory = sqlite3.Row
    con.execute("PRAGMA foreign_keys = ON")
    return con


def criar_banco():
    with closing(conectar()) as con:
        if con.execute("SELECT 1 FROM sqlite_master WHERE name = 'chamados'").fetchone():
            return
    BANCO.unlink()  # banco vazio ou incompleto: recria do zero
    with closing(conectar()) as con:
        for nome in ("schema.sql", "inserts.sql"):
            con.executescript((RAIZ / "database" / nome).read_text(encoding="utf-8"))
        con.commit()


def linhas(con, sql):
    return [dict(r) for r in con.execute(sql)]


def dados():
    with closing(conectar()) as con:
        return {
            "chamados": linhas(con, """
                SELECT c.id, c.titulo, c.descricao, c.prioridade, c.status,
                       c.criado_em, cat.nome AS categoria, s.nome AS solicitante,
                       t.nome AS tecnico,
                       (julianday(COALESCE(c.resolvido_em, 'now')) - julianday(c.criado_em)) * 24
                           > p.sla_horas AS atrasado
                FROM chamados c
                JOIN categorias cat ON cat.id = c.categoria_id
                JOIN usuarios s ON s.id = c.usuario_id
                JOIN prioridades p ON p.nome = c.prioridade
                LEFT JOIN usuarios t ON t.id = c.tecnico_id
                ORDER BY c.status = 'resolvido', p.peso DESC, c.id"""),
            "tecnicos": linhas(con, "SELECT * FROM vw_carga_tecnicos ORDER BY nome"),
            "categorias": linhas(con, "SELECT id, nome FROM categorias ORDER BY nome"),
            "usuarios": linhas(con, "SELECT id, nome FROM usuarios WHERE perfil = 'colaborador' ORDER BY nome"),
        }


class Handler(BaseHTTPRequestHandler):
    def responder(self, codigo, corpo, tipo="application/json"):
        if tipo == "application/json":
            corpo = json.dumps(corpo).encode("utf-8")
        self.send_response(codigo)
        self.send_header("Content-Type", f"{tipo}; charset=utf-8")
        self.send_header("Content-Length", str(len(corpo)))
        self.end_headers()
        self.wfile.write(corpo)

    def local(self):
        return self.headers.get("Host") in (f"localhost:{PORTA}", f"127.0.0.1:{PORTA}")

    def do_GET(self):
        if not self.local():
            return self.responder(403, {"erro": "Acesso negado"})
        if self.path == "/api/dados":
            return self.responder(200, dados())
        if self.path in ARQUIVOS:
            arquivo, tipo = ARQUIVOS[self.path]
            return self.responder(200, (RAIZ / arquivo).read_bytes(), tipo)
        self.responder(404, {"erro": "Não encontrado"})

    def do_POST(self):
        if not self.local() or self.headers.get("Content-Type") != "application/json":
            return self.responder(403, {"erro": "Acesso negado"})
        try:
            corpo = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
            with closing(conectar()) as con, con:
                if self.path == "/api/chamados":
                    titulo, descricao = corpo["titulo"].strip(), corpo["descricao"].strip()
                    if not titulo or not descricao:
                        raise ValueError
                    novo = con.execute(
                        "INSERT INTO chamados (titulo, descricao, prioridade, usuario_id, categoria_id) "
                        "VALUES (?, ?, ?, ?, ?)",
                        (titulo, descricao, corpo["prioridade"], corpo["usuario_id"], corpo["categoria_id"]),
                    ).lastrowid
                    r = con.execute(
                        "SELECT u.nome FROM chamados c LEFT JOIN usuarios u ON u.id = c.tecnico_id "
                        "WHERE c.id = ?", (novo,)).fetchone()
                    return_ = {"id": novo, "tecnico": r["nome"]}
                elif self.path == "/api/status":
                    anterior = {"em_andamento": "atribuido", "resolvido": "em_andamento"}[corpo["status"]]
                    n = con.execute(
                        "UPDATE chamados SET status = ? WHERE id = ? AND status = ?",
                        (corpo["status"], corpo["id"], anterior)).rowcount
                    if not n:
                        raise ValueError
                    return_ = {"id": corpo["id"]}
                else:
                    return self.responder(404, {"erro": "Não encontrado"})
            self.responder(200, return_)
        except (KeyError, ValueError, TypeError, AttributeError, sqlite3.IntegrityError):
            self.responder(400, {"erro": "Dados inválidos. Atualize a página e tente de novo."})


if __name__ == "__main__":
    faltando = [a for a, _ in ARQUIVOS.values() if not (RAIZ / a).is_file()]
    if faltando:
        raise SystemExit("Arquivos não encontrados em " + str(RAIZ) + ": " + ", ".join(faltando))
    criar_banco()
    print(f"Help Desk SQL em http://localhost:{PORTA}  (Ctrl+C para sair)")
    servidor = ThreadingHTTPServer(("127.0.0.1", PORTA), Handler)
    if "--abrir" in sys.argv:
        webbrowser.open(f"http://localhost:{PORTA}")
    servidor.serve_forever()