#!/usr/bin/env python3
"""Plain-English summaries for Level-4 Telco Tier-4 knowledge-graph nodes."""

from __future__ import annotations

import re
from typing import Any

PROGRAM_SUMMARIES: dict[str, tuple[str, str, str, str]] = {
    "TELCDR01": (
        "Loads raw CDRs from sequential input, validates MSISDN/type/date, writes unrated records to CDR KSDS.",
        "CDR ingestion",
        "Daily pipeline step 010 in TELDAY01; known fall-through bug on invalid CDRs.",
        "TELAPP1 billing — CDR processing",
    ),
    "TELAGG01": (
        "Aggregates sorted CDRs into per-subscriber usage totals for voice, data, and SMS.",
        "Usage aggregation",
        "TELDAY01 step 030; uses 2-digit year period (Y2070 risk).",
        "TELAPP1 billing",
    ),
    "TELRAT01": (
        "Rate engine: plan lookup, overage calculation, ALTER for enterprise unlimited, calls discount chain.",
        "Rating",
        "ALTER statement and circular dynamic CALL anti-patterns.",
        "TELAPP1 billing",
    ),
    "TELTAX01": (
        "Applies federal/state/local tax to rated usage output.",
        "Tax calculation",
        "Called from TELDSC01 in rating chain.",
        "TELAPP1 billing",
    ),
    "TELDSC01": (
        "Discount calculator; calls TELTAX01 and may dynamically call back to TELRAT01.",
        "Discount",
        "Circular dynamic CALL creates CAST analysis blind spot.",
        "TELAPP1 billing",
    ),
    "TELBIL01": (
        "Finalizes bills to VSAM TELBILLN and DB2 BILLS; dynamic CALL to HLASM TELPKDEC.",
        "Bill finalization",
        "Dual-write VSAM + DB2; mixed-language dependency.",
        "TELAPP1 billing",
    ),
    "TELEXT01": (
        "Extracts subscriber data via alternate index path for reporting.",
        "Subscriber extract",
        "TELBIL01 job companion step.",
        "TELAPP1 billing",
    ),
    "TELMTH01": (
        "Month-end close processing and GDG archive management.",
        "Month-end",
        "Calls TELGDG01; end-of-month batch.",
        "TELAPP1 billing",
    ),
    "TELGDG01": (
        "GDG generation management for CDR archive family.",
        "GDG utility",
        "Supports TELARCHV.CDRS generational data.",
        "TELAPP1 billing",
    ),
    "TELJUL01": (
        "Julian date conversion utility using YYDDD (2-digit year risk).",
        "Date utility",
        "Shared date math for billing periods.",
        "TELAPP1 billing",
    ),
    "TELPAY01": (
        "Posts payments: updates TELSUBFN balance, TELBILLN status, writes TELPAYFN.",
        "Payment posting",
        "Cross-app VSAM access — TELAPP2 touches TELAPP1 files.",
        "TELAPP2 payments",
    ),
    "TELDISP01": (
        "Processes billing disputes against subscriber and bill VSAM files.",
        "Dispute handling",
        "Cross-app VSAM on TELSUBFN and TELBILLN.",
        "TELAPP2 payments",
    ),
    "TELDEAD1": (
        "Dormant inter-carrier settlement — WS-SETTLEMENT-FLAG never set.",
        "Dead code",
        "CAST dead-code demo; not in JCL.",
        "TELAPP1 legacy",
    ),
    "TELDEAD2": (
        "Orphan program with no JCL references.",
        "Dead code",
        "Disconnected CAST node.",
        "TELAPP1 legacy",
    ),
    "TELDEAD3": (
        "Discontinued premium SMS reverse charge logic.",
        "Dead code",
        "Premium SMS ended 2018.",
        "TELAPP1 legacy",
    ),
    "TELCMEN": ("CICS main menu transaction TMEN.", "CICS menu", "3270 entry screen.", "TELAPP1 online"),
    "TELCICS1": ("CICS subscriber/bill inquiry TINQ.", "CICS inquiry", "Screen 1 of payment dialog.", "TELAPP1 online"),
    "TELCICS2": ("CICS payment entry TPAY.", "CICS payment", "Screen 2; uses COMMAREA.", "TELAPP1 online"),
    "TELCICS3": ("CICS payment confirmation TCNF.", "CICS confirm", "Screen 3; completes dialog.", "TELAPP1 online"),
}

JCL_SUMMARIES: dict[str, str] = {
    "TELDAY01": "Daily CDR pipeline: TELCDR01 → SORT → TELAGG01 → GDG archive.",
    "TELRAT01": "Rating job invoking TELRATPR procedure (TELRAT01/TELTAX01/TELDSC01 chain).",
    "TELBIL01": "Bill finalization: TELEXT01 + TELBIL01 with DB2 bind.",
    "TELPAY01": "Payment posting batch — demonstrates TELAPP2 cross-app VSAM access.",
    "TELMTH01": "Month-end close and CDR archive rollover.",
    "TELGDG01": "GDG base definition and generation management.",
    "TELSRT01": "Standalone sort utility for CDR files.",
    "TELRST01": "Recovery/restart job for failed billing cycle.",
    "TELDISP01": "Dispute processing batch job.",
    "TELCICS": "CICS region definition and program install reference.",
    "TELRACF": "RACF security profile reference for datasets and transactions.",
    "TELHLASM": "Assemble and link TELPKDEC HLASM subroutine.",
    "TELVSM01": "IDCAMS define CDR VSAM clusters.",
    "TELVSM02": "IDCAMS define subscriber KSDS and alternate index.",
    "TELVSM03": "IDCAMS define bill and payment KSDS.",
    "TELVSM04": "BLDINDEX for subscriber alternate index.",
    "TELVSM05": "IDCAMS define plan master VSAM.",
}

COPYBOOK_SUMMARIES: dict[str, str] = {
    "CDRRECRD": "Call detail record layout with REDEFINES for voice/data/SMS — shared by 9+ programs.",
    "SUBRECRD": "Subscriber master record for TELSUBFN VSAM.",
    "BILLREC": "Bill/invoice KSDS record — OP/PD/PT/OD/DS/WO status codes.",
    "PLANREC": "Rate plan master record mirroring DB2 RATE_PLANS.",
    "COMMAREA": "512-byte CICS COMMAREA for TINQ→TPAY→TCNF dialog.",
    "ERRCODES": "Shared application error code table.",
    "WRKSTORE": "Working storage nesting SUBRECRD and ERRCODES.",
    "DCLSUBS": "DB2 DCLGEN for SUBSCRIBERS table.",
    "DCLBILLS": "DB2 DCLGEN for BILLS table.",
    "DCLRATES": "DB2 DCLGEN for RATE_PLANS table.",
    "DCLPAYS": "DB2 DCLGEN for payments.",
}

VSAM_SUMMARIES: dict[str, str] = {
    "TELSUBFN": "Subscriber master KSDS — owned by TELAPP1, shared with TELAPP2.",
    "TELBILLN": "Bill KSDS — owned by TELAPP1, updated by TELPAY01.",
    "TELPAYFN": "Payment history KSDS — owned by TELAPP2.",
    "TELCO.CDR.RATED.KSDS": "Rated CDR KSDS from TELCDR01.",
    "TELCO.PLAN.MASTER.KSDS": "Plan rate table VSAM for TELRAT01.",
    "TELARCHV.CDRS": "5-generation GDG for CDR archive.",
}


def _excerpt(t: str, n: int) -> str:
    t = re.sub(r"\s+", " ", t).strip()
    return t[:n] + ("..." if len(t) > n else "")


def _first_sentence(t: str) -> str:
    if not t:
        return ""
    s = t.split(".")[0].strip()
    return s + "." if s and not s.endswith(".") else s


def enrich_node(node: dict[str, Any]) -> dict[str, Any]:
    ntype = node.get("type", "")
    meta = dict(node.get("metadata") or {})
    name = node.get("name", "")
    content = node.get("content") or ""
    sem = node.get("semantic_description") or ""
    prog = meta.get("program_id", name)

    if prog in PROGRAM_SUMMARIES:
        summary, purpose, what, domain = PROGRAM_SUMMARIES[prog]
    elif name in JCL_SUMMARIES:
        summary = JCL_SUMMARIES[name]
        purpose = f"JCL job {name}"
        what = summary
        domain = "Telco billing batch orchestration"
    elif name in COPYBOOK_SUMMARIES:
        summary = COPYBOOK_SUMMARIES[name]
        purpose = "COBOL copybook"
        what = summary
        domain = "Shared data structures — TELCO Tier-4"
    elif name in VSAM_SUMMARIES:
        summary = VSAM_SUMMARIES[name]
        purpose = "VSAM dataset"
        what = summary
        domain = "TELAPP1/TELAPP2 data tier"
    elif ntype == "Application":
        summary = sem or f"Logical application {name}"
        purpose = "Application boundary"
        what = content[:300]
        domain = "CAST modernization boundary"
    elif ntype == "BusinessRule":
        summary = sem or f"Business rule {name}"
        purpose = "Documented billing rule or defect"
        what = _excerpt(content, 300)
        domain = "Reverse-engineered from COBOL"
    elif ntype == "AntiPattern":
        summary = sem or f"Anti-pattern {name}"
        purpose = "CAST analysis demo"
        what = _excerpt(content, 300)
        domain = "Technical debt"
    elif ntype == "CicsTransaction":
        summary = sem or f"CICS transaction {name}"
        purpose = "Online transaction"
        what = content[:200]
        domain = "CSR 3270 workflows"
    elif ntype == "Project":
        summary = sem
        purpose = "Telco Tier-4 Mainframe Demo"
        what = content
        domain = "Telecom billing CAST + Hercules lab"
    elif ntype == "DocChunk":
        summary = _first_sentence(sem) or _excerpt(content, 280)
        purpose = "Documentation"
        what = summary
        domain = "reverse-engineering / README"
    elif ntype == "CodeChunk":
        summary = sem or f"Code section in {prog}"
        purpose = meta.get("section", "COBOL logic")
        what = _excerpt(content, 250)
        domain = f"{prog} source"
    elif ntype == "Db2Table":
        summary = sem or f"DB2 table {name}"
        purpose = "Relational persistence"
        what = _excerpt(content, 200)
        domain = "TELDB database"
    else:
        summary = _first_sentence(sem) or _excerpt(content, 200) or f"{ntype} {name}"
        purpose = ntype
        what = sem or summary
        domain = "Level-4 Telco Tier-4"

    if len(summary) < 15:
        summary = f"{ntype} '{name}' in Telco Tier-4 billing demo."

    node["summary"] = summary
    parts = [summary]
    if what and what != summary:
        parts.append(what)
    parts.append(f"Context: {domain}")
    if meta.get("source_path"):
        parts.append(f"Source: {meta['source_path']}")
    node["semantic_description"] = " ".join(parts)
    meta.update(
        {
            "summary": summary,
            "purpose": purpose,
            "what_it_does": what if isinstance(what, str) else summary,
            "domain_context": domain,
            "key_facts": [name, ntype],
        }
    )
    node["metadata"] = meta
    return node


def enrich_graph(graph: dict[str, Any]) -> dict[str, Any]:
    for i, node in enumerate(graph.get("nodes", [])):
        graph["nodes"][i] = enrich_node(node)
    graph.setdefault("metadata", {})["enrichment_version"] = "1.0-level4-telecom"
    return graph
