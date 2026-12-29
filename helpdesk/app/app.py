"""Cria o banco em memória e demonstra a distribuição automática."""
import sqlite3
from pathlib import Path

DB = Path(__file__).resolve().parent.parent / "database"
con = sqlite3.connect(":memory:")
for arquivo in ("schema.sql", "inserts.sql"):
    con.executescript((DB / arquivo).read_text(encoding="utf-8"))


def mostrar(titulo):
    print(f"\n== {titulo} ==")
    for linha in con.execute(
        """SELECT c.id, c.titulo, c.prioridade, c.status, COALESCE(u.nome, '(na fila)')
           FROM chamados c LEFT JOIN usuarios u ON u.id = c.tecnico_id ORDER BY c.id"""
    ):
        print(" | ".join(map(str, linha)))


mostrar("Distribuição inicial")
con.execute("UPDATE chamados SET status = 'resolvido' WHERE id = 1")
mostrar("Depois de resolver o chamado 1")
