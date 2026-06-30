#!/usr/bin/env python3
"""Knowledge graph builder for Level-4 Telco Tier-4 Mainframe Demo."""

from __future__ import annotations

import hashlib
import json
import re
from dataclasses import dataclass, field, asdict
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from cast_enrichment import enrich_graph_with_cast_safe
from semantic_enrichment import enrich_graph

PROJECT_ROOT = Path(__file__).resolve().parent.parent
SOURCE_ROOT = PROJECT_ROOT / "TELCO-MAINFRAME-DEMO-TIER4"
OUTPUT_JSON = Path(__file__).resolve().parent / "level4_knowledge_graph.json"

TELAPP1_PROGRAMS = {
    "TELCDR01", "TELAGG01", "TELRAT01", "TELTAX01", "TELDSC01",
    "TELBIL01", "TELEXT01", "TELMTH01", "TELJUL01", "TELGDG01",
    "TELDEAD1", "TELDEAD2", "TELDEAD3",
    "TELCMEN", "TELCICS1", "TELCICS2", "TELCICS3",
}
TELAPP2_PROGRAMS = {"TELPAY01", "TELDISP01"}

CICS_TXNS: dict[str, dict[str, str]] = {
    "TMEN": {"program": "TELCMEN", "map": "TELBMS01", "function": "Main menu"},
    "TINQ": {"program": "TELCICS1", "map": "TELBMS02", "function": "Subscriber/bill inquiry"},
    "TPAY": {"program": "TELCICS2", "map": "TELBMS03", "function": "Payment entry"},
    "TCNF": {"program": "TELCICS3", "map": "TELBMS04", "function": "Payment confirmation"},
}

VSAM_DATASETS: dict[str, dict[str, str]] = {
    "TELSUBFN": {"owner": "TELAPP1", "desc": "Subscriber master KSDS"},
    "TELBILLN": {"owner": "TELAPP1", "desc": "Bill invoice KSDS"},
    "TELPAYFN": {"owner": "TELAPP2", "desc": "Payment history KSDS"},
    "TELCO.CDR.RATED.KSDS": {"owner": "TELAPP1", "desc": "Rated CDR KSDS"},
    "TELCO.PLAN.MASTER.KSDS": {"owner": "TELAPP1", "desc": "Plan rate master"},
    "TELARCHV.CDRS": {"owner": "TELAPP1", "desc": "CDR archive GDG base"},
}

JCL_PIPELINE = [
    "TELVSM01", "TELVSM02", "TELVSM03", "TELVSM04", "TELVSM05",
    "TELDAY01", "TELRAT01", "TELBIL01", "TELPAY01", "TELMTH01",
]

JCL_EXECUTES: dict[str, list[str]] = {
    "TELDAY01": ["TELCDR01", "TELAGG01"],
    "TELRAT01": ["TELRAT01", "TELTAX01", "TELDSC01"],
    "TELBIL01": ["TELEXT01", "TELBIL01"],
    "TELPAY01": ["TELPAY01"],
    "TELMTH01": ["TELMTH01", "TELGDG01"],
    "TELDISP01": ["TELDISP01"],
    "TELHLASM": ["TELPKDEC"],
}

PROGRAM_CALLS: list[tuple[str, str, str]] = [
    ("TELRAT01", "TELDSC01", "CALL discount chain"),
    ("TELDSC01", "TELTAX01", "CALL tax"),
    ("TELDSC01", "TELRAT01", "dynamic circular CALL"),
    ("TELBIL01", "TELPKDEC", "dynamic CALL HLASM"),
    ("TELMTH01", "TELGDG01", "CALL GDG utility"),
]

CROSS_APP_VSAM: list[tuple[str, str]] = [
    ("TELPAY01", "TELSUBFN"),
    ("TELPAY01", "TELBILLN"),
    ("TELDISP01", "TELSUBFN"),
    ("TELDISP01", "TELBILLN"),
]

ANTI_PATTERNS: list[dict[str, str]] = [
    {
        "id": "ap_fallthrough",
        "name": "Paragraph fall-through",
        "file": "BATCH/TELCDR01.cbl",
        "desc": "INVALID-CDR lacks EXIT — invalid CDRs may be written to KSDS",
    },
    {
        "id": "ap_alter",
        "name": "ALTER statement",
        "file": "BATCH/TELRAT01.cbl",
        "desc": "Dynamic GO TO for ENT-UNLT enterprise plan",
    },
    {
        "id": "ap_dynamic_call",
        "name": "Dynamic CALL",
        "file": "BATCH/TELBIL01.cbl",
        "desc": "CALL WS-PACK-PGMNAME targets TELPKDEC",
    },
    {
        "id": "ap_circular",
        "name": "Circular dynamic CALL",
        "file": "BATCH/TELDSC01.cbl",
        "desc": "TELRAT01 → TELDSC01 → TELRAT01 cycle",
    },
    {
        "id": "ap_cross_app",
        "name": "Cross-app VSAM coupling",
        "file": "BATCH/TELPAY01.cbl",
        "desc": "TELAPP2 accesses TELSUBFN and TELBILLN owned by TELAPP1",
    },
    {
        "id": "ap_yy_date",
        "name": "2-digit year",
        "file": "BATCH/TELAGG01.cbl",
        "desc": "WS-PERIOD-YY pivot fails after 2070",
    },
    {
        "id": "ap_dead_code",
        "name": "Dead code",
        "file": "BATCH/TELDEAD1.cbl",
        "desc": "Settlement flag never set; orphan TELDEAD2",
    },
    {
        "id": "ap_redefines",
        "name": "REDEFINES copybook",
        "file": "COPYBOOKS/CDRRECRD.cpy",
        "desc": "Voice/data/SMS share 60-byte area",
    },
]

DB2_TABLES = ["SUBSCRIBERS", "BILLS", "RATE_PLANS"]


@dataclass
class KGNode:
    id: str
    type: str
    name: str
    content: str
    semantic_description: str
    metadata: dict[str, Any] = field(default_factory=dict)
    relationships: list[dict[str, Any]] = field(default_factory=list)
    extra_labels: list[str] = field(default_factory=list)

    def add_rel(self, rel_type: str, target_id: str, **props: Any) -> None:
        self.relationships.append(
            {"relationship_type": rel_type, "target_id": target_id, **props}
        )


def _slug(t: str) -> str:
    return re.sub(r"[^a-zA-Z0-9]+", "_", t).strip("_").lower()


def _cid(prefix: str, *parts: str) -> str:
    raw = ":".join([prefix, *parts])
    return raw if len(raw) < 120 else f"{prefix}:{hashlib.sha256(raw.encode()).hexdigest()[:16]}"


def _excerpt_paragraph(text: str, start: int, max_lines: int = 30) -> str:
    return "\n".join(text[start:].splitlines()[:max_lines])


def chunk_cobol(path: Path, project_id: str, app_id: str) -> list[KGNode]:
    text = path.read_text(encoding="utf-8", errors="replace")
    lines = text.splitlines()
    rel = str(path.relative_to(PROJECT_ROOT))
    m = re.search(r"PROGRAM-ID\.\s*(\w+)", text, re.I)
    prog_id = m.group(1) if m else path.stem.upper()
    nodes: list[KGNode] = []

    file_n = KGNode(
        id=_cid("file", path.name),
        type="File",
        name=path.name,
        content=text[:4000],
        semantic_description=f"COBOL source {path.name} — program {prog_id}",
        metadata={"source_path": rel, "language": "COBOL", "line_count": len(lines)},
        extra_labels=["SourceFile", "CobolSource"],
    )
    file_n.add_rel("BELONGS_TO", project_id)
    file_n.add_rel("PART_OF", app_id)
    nodes.append(file_n)

    prog = KGNode(
        id=_cid("program", prog_id),
        type="CobolProgram",
        name=prog_id,
        content="\n".join(lines[:40]),
        semantic_description=f"COBOL program {prog_id} in telco billing estate",
        metadata={"source_path": rel, "program_id": prog_id, "chunking_strategy": "program_identity"},
        extra_labels=["KnowledgeChunk", "CobolProgram"],
    )
    prog.add_rel("DEFINED_IN", file_n.id)
    prog.add_rel("BELONGS_TO", project_id)
    prog.add_rel("PART_OF", app_id)
    file_n.add_rel("CONTAINS", prog.id)
    nodes.append(prog)

    for assign in re.findall(r"ASSIGN TO (\w+)", text, re.I):
        prog.add_rel("USES_DD", _cid("dd", assign))

    if prog_id == "TELCDR01":
        pm = re.search(r"INVALID-CDR\.", text, re.I)
        if pm:
            ls = text[: pm.start()].count("\n") + 1
            br = KGNode(
                id=_cid("rule", "cdr_fallthrough"),
                type="BusinessRule",
                name="CDR validation fall-through defect",
                content=_excerpt_paragraph(text, pm.start()),
                semantic_description="Invalid CDRs may fall through to WRITE-CDR-RECORD — no EXIT on INVALID-CDR",
                metadata={"section": "INVALID-CDR", "line_start": ls, "chunking_strategy": "defect"},
                extra_labels=["KnowledgeChunk", "BusinessRule", "Defect"],
            )
            br.add_rel("IMPLEMENTED_IN", prog.id)
            prog.add_rel("HAS_DEFECT", br.id)
            nodes.append(br)

    if prog_id == "TELRAT01":
        pm = re.search(r"ALTER\s+", text, re.I)
        if pm:
            ls = text[: pm.start()].count("\n") + 1
            ap = KGNode(
                id=_cid("ap", "telrat01_alter"),
                type="AntiPattern",
                name="ALTER in TELRAT01",
                content=_excerpt_paragraph(text, pm.start(), 15),
                semantic_description="ALTER changes GO TO target at runtime for ENT-UNLT plan",
                metadata={"line_start": ls, "anti_pattern": "ALTER"},
                extra_labels=["KnowledgeChunk", "AntiPattern"],
            )
            ap.add_rel("FOUND_IN", prog.id)
            nodes.append(ap)

    for i, m in enumerate(re.finditer(r"EXEC CICS(.*?)END-EXEC", text, re.DOTALL | re.I)):
        block = m.group(0).strip()
        ls = text[: m.start()].count("\n") + 1
        cn = KGNode(
            id=_cid("cics", prog_id, str(i)),
            type="CicsChunk",
            name=f"{prog_id} CICS {i + 1}",
            content=block[:1500],
            semantic_description=f"CICS command block in {prog_id} at line {ls}",
            metadata={"program_id": prog_id, "line_start": ls, "chunking_strategy": "cics_block"},
            extra_labels=["KnowledgeChunk", "CicsChunk"],
        )
        cn.add_rel("PART_OF", prog.id)
        nodes.append(cn)

    for i, m in enumerate(re.finditer(r"EXEC SQL(.*?)END-EXEC", text, re.DOTALL | re.I)):
        block = m.group(0).strip()
        ls = text[: m.start()].count("\n") + 1
        sn = KGNode(
            id=_cid("sql", prog_id, str(i)),
            type="SqlChunk",
            name=f"{prog_id} SQL {i + 1}",
            content=block[:1500],
            semantic_description=f"Embedded DB2 SQL in {prog_id}",
            metadata={"program_id": prog_id, "line_start": ls, "chunking_strategy": "sql_block"},
            extra_labels=["KnowledgeChunk", "SqlChunk"],
        )
        sn.add_rel("PART_OF", prog.id)
        nodes.append(sn)

    return nodes


def chunk_copybook(path: Path, project_id: str) -> KGNode:
    text = path.read_text(encoding="utf-8", errors="replace")
    rel = str(path.relative_to(PROJECT_ROOT))
    n = KGNode(
        id=_cid("copybook", path.stem),
        type="Copybook",
        name=path.stem,
        content=text[:2000],
        semantic_description=f"COBOL copybook {path.stem}",
        metadata={"source_path": rel, "chunking_strategy": "copybook"},
        extra_labels=["KnowledgeChunk", "Copybook"],
    )
    n.add_rel("BELONGS_TO", project_id)
    return n


def chunk_jcl(path: Path, project_id: str) -> KGNode:
    text = path.read_text(encoding="utf-8", errors="replace")
    rel = str(path.relative_to(PROJECT_ROOT))
    job = path.stem.upper()
    n = KGNode(
        id=_cid("jcl", job),
        type="JclJob",
        name=job,
        content=text[:3000],
        semantic_description=f"JCL job {job} for telco billing",
        metadata={"source_path": rel, "chunking_strategy": "jcl"},
        extra_labels=["KnowledgeChunk", "JclJob"],
    )
    n.add_rel("BELONGS_TO", project_id)
    for pgm in re.findall(r"EXEC PGM=(\w+)", text, re.I):
        n.add_rel("EXECUTES_PROGRAM", _cid("program", pgm.upper()))
    for ds in re.findall(r"DSN=([\w.+()&]+)", text, re.I):
        clean = ds.replace("(", "_").replace(")", "").replace("&", "")
        n.add_rel("USES_DATASET", _cid("dataset", clean))
    return n


def chunk_markdown(path: Path, project_id: str) -> list[KGNode]:
    text = path.read_text(encoding="utf-8", errors="replace")
    rel = str(path.relative_to(PROJECT_ROOT))
    nodes = []
    for i, sec in enumerate(re.split(r"(?=^#{1,3} )", text, flags=re.M)):
        sec = sec.strip()
        if len(sec) < 40:
            continue
        tm = re.match(r"^#{1,3}\s+(.+)$", sec, re.M)
        title = tm.group(1).strip() if tm else f"Section {i}"
        n = KGNode(
            id=_cid("doc", _slug(path.stem), str(i)),
            type="DocChunk",
            name=f"{path.stem}: {title}",
            content=sec[:5000],
            semantic_description=f"Telco Tier-4 documentation — {title}",
            metadata={"source_path": rel, "section_title": title, "chunk_index": i},
            extra_labels=["KnowledgeChunk", "DocChunk"],
        )
        n.add_rel("DOCUMENTS", project_id)
        nodes.append(n)
    return nodes


def build_graph() -> dict[str, Any]:
    all_nodes: list[KGNode] = []
    pid = "project:level4_telco_tier4"
    app1 = "application:telapp1"
    app2 = "application:telapp2"

    project = KGNode(
        id=pid,
        type="Project",
        name="Telco Tier-4 Mainframe Demo",
        content="CAST-ready telecom billing estate: TELAPP1 billing + TELAPP2 payments",
        semantic_description=(
            "Tier-4 telco billing demo with deliberate anti-patterns for CAST Imaging. "
            "Batch COBOL, CICS online, VSAM, DB2, JCL, HLASM, REXX."
        ),
        metadata={"domain": "telecom_billing", "tier": "4", "platform": "IBM z/OS"},
        extra_labels=["Project"],
    )
    all_nodes.append(project)

    for aid, name, desc, progs in [
        (app1, "TELAPP1", "Billing application — CDR, rating, billing, CICS", TELAPP1_PROGRAMS),
        (app2, "TELAPP2", "Payment application — payments and disputes", TELAPP2_PROGRAMS),
    ]:
        an = KGNode(
            id=aid,
            type="Application",
            name=name,
            content=desc,
            semantic_description=desc,
            metadata={"application_id": name},
            extra_labels=["Application", "KnowledgeChunk"],
        )
        an.add_rel("BELONGS_TO", pid)
        all_nodes.append(an)

    for ds, info in VSAM_DATASETS.items():
        n = KGNode(
            id=_cid("dataset", ds.replace(".", "_")),
            type="VsamDataset",
            name=ds,
            content=info["desc"],
            semantic_description=f"VSAM/GDG {ds}: {info['desc']} (owner {info['owner']})",
            metadata={"dsname": ds, "owner": info["owner"]},
            extra_labels=["VsamDataset", "KnowledgeChunk"],
        )
        n.add_rel("BELONGS_TO", pid)
        n.add_rel("OWNED_BY", _cid("application", info["owner"].lower()))
        all_nodes.append(n)

    for dd, desc in [
        ("CDRINPUT", "Raw CDR sequential input"),
        ("CDROUTPT", "CDR KSDS output"),
        ("AGGINPUT", "Sorted CDR for aggregation"),
        ("PLANFILE", "Plan master VSAM"),
        ("TELSUBFN", "Subscriber KSDS — cross-app"),
        ("TELBILLN", "Bill KSDS — cross-app"),
        ("TELPAYFN", "Payment KSDS"),
    ]:
        n = KGNode(
            id=_cid("dd", dd),
            type="DdName",
            name=dd,
            content=desc,
            semantic_description=f"DD name {dd} — {desc}",
            extra_labels=["DdName", "KnowledgeChunk"],
        )
        n.add_rel("BELONGS_TO", pid)
        all_nodes.append(n)

    for trans, info in CICS_TXNS.items():
        n = KGNode(
            id=_cid("cics_tx", trans),
            type="CicsTransaction",
            name=trans,
            content=json.dumps(info),
            semantic_description=info["function"],
            metadata=info,
            extra_labels=["CicsTransaction", "KnowledgeChunk"],
        )
        n.add_rel("EXECUTES_PROGRAM", _cid("program", info["program"]))
        n.add_rel("USES_MAPSET", _cid("bms", info["map"]))
        n.add_rel("BELONGS_TO", pid)
        n.add_rel("PART_OF", app1)
        all_nodes.append(n)

    for ap in ANTI_PATTERNS:
        n = KGNode(
            id=_cid("anti", ap["id"]),
            type="AntiPattern",
            name=ap["name"],
            content=ap["desc"],
            semantic_description=ap["desc"],
            metadata={"source_file": ap["file"]},
            extra_labels=["AntiPattern", "KnowledgeChunk"],
        )
        n.add_rel("BELONGS_TO", pid)
        n.add_rel("DOCUMENTED_IN", pid)
        all_nodes.append(n)

    for table in DB2_TABLES:
        n = KGNode(
            id=_cid("db2", table),
            type="Db2Table",
            name=table,
            content=f"TELDB.{table}",
            semantic_description=f"DB2 table TELDB.{table} from TELDDL01.sql",
            metadata={"schema": "TELDB"},
            extra_labels=["Db2Table", "KnowledgeChunk"],
        )
        n.add_rel("BELONGS_TO", pid)
        all_nodes.append(n)

    if SOURCE_ROOT.exists():
        for cbl in sorted((SOURCE_ROOT / "BATCH").glob("*.cbl")):
            prog = cbl.stem.upper()
            app = app1 if prog in TELAPP1_PROGRAMS else app2 if prog in TELAPP2_PROGRAMS else app1
            all_nodes.extend(chunk_cobol(cbl, pid, app))

        for cbl in sorted((SOURCE_ROOT / "ONLINE").glob("*.cbl")):
            all_nodes.extend(chunk_cobol(cbl, pid, app1))

        for cpy in sorted((SOURCE_ROOT / "COPYBOOKS").glob("*.cpy")):
            all_nodes.append(chunk_copybook(cpy, pid))

        for jcl in sorted((SOURCE_ROOT / "JCL").glob("*.jcl")):
            all_nodes.append(chunk_jcl(jcl, pid))
        proc_dir = SOURCE_ROOT / "JCL" / "PROCS"
        if proc_dir.exists():
            for jcl in sorted(proc_dir.glob("*.jcl")):
                all_nodes.append(chunk_jcl(jcl, pid))

        for jcl in sorted((SOURCE_ROOT / "VSAM").glob("*.jcl")):
            all_nodes.append(chunk_jcl(jcl, pid))

        bms_dir = SOURCE_ROOT / "ONLINE" / "BMS"
        if bms_dir.exists():
            for bms in sorted(bms_dir.glob("*.bms")):
                rel = str(bms.relative_to(PROJECT_ROOT))
                n = KGNode(
                    id=_cid("bms", bms.stem),
                    type="BmsMap",
                    name=bms.stem,
                    content=bms.read_text(encoding="utf-8", errors="replace")[:2000],
                    semantic_description=f"BMS mapset {bms.stem} for CICS 3270 screens",
                    metadata={"source_path": rel},
                    extra_labels=["BmsMap", "KnowledgeChunk"],
                )
                n.add_rel("BELONGS_TO", pid)
                all_nodes.append(n)

        ddl = SOURCE_ROOT / "DB2" / "TELDDL01.sql"
        if ddl.exists():
            n = KGNode(
                id=_cid("file", "TELDDL01.sql"),
                type="File",
                name="TELDDL01.sql",
                content=ddl.read_text(encoding="utf-8", errors="replace")[:5000],
                semantic_description="DB2 DDL for SUBSCRIBERS, BILLS, RATE_PLANS",
                metadata={"source_path": str(ddl.relative_to(PROJECT_ROOT)), "language": "SQL"},
                extra_labels=["SourceFile", "Db2Ddl"],
            )
            n.add_rel("BELONGS_TO", pid)
            all_nodes.append(n)

        asm = SOURCE_ROOT / "HLASM" / "TELPKDEC.asm"
        if asm.exists():
            n = KGNode(
                id=_cid("program", "TELPKDEC"),
                type="AssemblerProgram",
                name="TELPKDEC",
                content=asm.read_text(encoding="utf-8", errors="replace")[:2000],
                semantic_description="HLASM packed-decimal subroutine called from TELBIL01",
                metadata={"source_path": str(asm.relative_to(PROJECT_ROOT)), "language": "HLASM"},
                extra_labels=["AssemblerProgram", "KnowledgeChunk"],
            )
            n.add_rel("BELONGS_TO", pid)
            n.add_rel("PART_OF", app1)
            all_nodes.append(n)

        for rexx in sorted((SOURCE_ROOT / "REXX").glob("*.rexx")):
            rel = str(rexx.relative_to(PROJECT_ROOT))
            n = KGNode(
                id=_cid("rexx", rexx.stem),
                type="RexxScript",
                name=rexx.stem,
                content=rexx.read_text(encoding="utf-8", errors="replace")[:1500],
                semantic_description=f"REXX utility {rexx.stem}",
                metadata={"source_path": rel},
                extra_labels=["RexxScript", "KnowledgeChunk"],
            )
            n.add_rel("BELONGS_TO", pid)
            all_nodes.append(n)

    re_dir = PROJECT_ROOT / "reverse-engineering"
    if re_dir.exists():
        for md in sorted(re_dir.glob("*.md")):
            all_nodes.extend(chunk_markdown(md, pid))

    for md in [PROJECT_ROOT / "TELCO-MAINFRAME-DEMO-TIER4" / "README.md"]:
        if md.exists():
            all_nodes.extend(chunk_markdown(md, pid))

    node_ids = {n.id for n in all_nodes}
    for i, job in enumerate(JCL_PIPELINE):
        jid = _cid("jcl", job)
        if jid in node_ids and i > 0:
            prev = _cid("jcl", JCL_PIPELINE[i - 1])
            for n in all_nodes:
                if n.id == jid:
                    n.add_rel("FOLLOWS", prev)

    for job, programs in JCL_EXECUTES.items():
        jid = _cid("jcl", job)
        for pgm in programs:
            pid_prog = _cid("program", pgm)
            for n in all_nodes:
                if n.id == jid:
                    n.add_rel("EXECUTES_PROGRAM", pid_prog)

    for src, tgt, note in PROGRAM_CALLS:
        for n in all_nodes:
            if n.id == _cid("program", src):
                n.add_rel("CALLS_PROGRAM", _cid("program", tgt), note=note)

    for prog, ds in CROSS_APP_VSAM:
        for n in all_nodes:
            if n.id == _cid("program", prog):
                n.add_rel("CROSS_APP_ACCESS", _cid("dataset", ds.replace(".", "_")))
                n.add_rel("USES_DATASET", _cid("dataset", ds.replace(".", "_")))

    nodes_out, rels_out, seen = [], [], set()
    for n in all_nodes:
        nodes_out.append(asdict(n))
        for r in n.relationships:
            k = (n.id, r["relationship_type"], r["target_id"])
            if k not in seen:
                seen.add(k)
                rels_out.append(
                    {
                        "source_id": n.id,
                        "relationship_type": r["relationship_type"],
                        "target_id": r["target_id"],
                    }
                )

    graph = enrich_graph(
        {
            "metadata": {
                "name": "Level-4 Telco Tier-4 Knowledge Graph",
                "project": "Level-4-TELCO-TIER4",
                "version": "1.1.0-cast",
                "generated_at": datetime.now(timezone.utc).isoformat(),
                "node_count": len(nodes_out),
                "relationship_count": len(rels_out),
                "neo4j_database": "telecom",
            },
            "nodes": nodes_out,
            "relationships": rels_out,
        }
    )
    return enrich_graph_with_cast_safe(graph)


def main() -> None:
    graph = build_graph()
    OUTPUT_JSON.write_text(json.dumps(graph, indent=2), encoding="utf-8")
    print(f"Wrote {graph['metadata']['node_count']} nodes, {graph['metadata']['relationship_count']} rels")
    print(OUTPUT_JSON)


if __name__ == "__main__":
    main()
