# Benchmarks

civyk-recall's own measured results. Each section gives the date, the method, the dataset and
the hardware as recorded when it was measured. Numbers are reported as measured, with their
limits; none is a comparison with another product.

## 1. Long-term conversational memory: LongMemEval-S

**Date:** 2026-11-29.

### Held-out result

| Measure | Result |
| --- | --- |
| Questions | 100 held-out questions of LongMemEval-S |
| Accuracy | pass 1: 90, pass 2: 92, **mean 91.0%** |
| Remote LLM calls when memory is written (100 histories) | **0** |
| Context limit | 56,000-token selection budget |
| Context per question (mean) | 56.4k tokens |
| Evidence-session recall@5 | **95.1** |
| Retrieval median, end to end | **42.7 ms** |

By question type, mean correct over the two passes:

| Question type | Questions | Correct (mean) |
| --- | --- | --- |
| single-session user | 14 | 14.0 |
| single-session assistant | 11 | 11.0 |
| single-session preference | 6 | 5.0 |
| multi-session | 27 | 23.5 |
| knowledge-update | 15 | 13.0 |
| temporal reasoning | 27 | 24.5 |

### Method

| Item | Value |
| --- | --- |
| Dataset | LongMemEval-S, cleaned: Hugging Face `xiaowu0162/longmemeval-cleaned` at revision `98d7416c` |
| Held-out slice | 100 questions, stratified by question type, first in file order |
| Runner | An open-source LongMemEval RAG runner at a pinned commit, RAG mode |
| Answerer | `claude-sonnet-5-5` on the Anthropic API, default settings |
| Judge | `claude-haiku-5-5` on the Anthropic API, with per-type LongMemEval judge prompts |
| Passes | Two answer passes over the same contexts, one judge pass each |
| Host | Windows 11, Docker Desktop (WSL2), CPU only |

How civyk-recall was configured:

- One record per conversation turn, retrieved by the hybrid retriever: exact, lexical (BM25F) and
  semantic (all-MiniLM-L6-v2, a local model) channels fused by reciprocal-rank fusion.
- The recall request's `semantic_weight` was 0.8 for this conversation corpus. The product default
  for every bank stays 0.15.
- The answerer got up to about 56k tokens of selected sessions, best hit first, each dated.
- No remote LLM is called when a turn is written or retrieved. Embeddings are computed locally.

The semantic weight and the 56k budget were chosen on a separate tuning slice of 100 questions
drawn from the 400 outside the held-out slice, with the same stratification.

Evidence-session recall@5 counts LongMemEval's `has_answer` sessions among the first five
retrieved.

### Full runs (33k-token context)

These used a 33k-token context, not the 56k held-out configuration.

| Run | Result |
| --- | --- |
| LongMemEval-S, all 500 questions | Every gold session reaches the context on 478 of the 479 questions that have labelled evidence sessions. Evidence-session recall@5 96.5% and recall@10 98.3% over those 479. With Claude Haiku 5.5 on the API as answerer and judge: 446 of 500 (89.2%) on judge pass 1, 444 of 500 (88.8%) on judge pass 2 |
| LoCoMo-10, retrieval only | Every gold session reaches the context on 1,531 of the 1,531 questions with labelled evidence (of 1,540 scored). Recall@5 79.7%, recall@10 90.3% |

### Limits

- 100 held-out questions and two answer passes. Two passes over an identical context, with the
  same answerer and judge, differed on 1 to 9 questions in 100, so differences of a few points are
  within run-to-run and judge noise.
- The held-out slice was used more than once (earlier scored runs, answerer and prompt smoke
  tests, a per-question diagnosis); the tuning choices were made on separate slices.
- One answerer and one judge. The judge's own variation is real.
- Retrieval latencies are end to end on a CPU-only Windows host and are indicative only.

## 2. Memory retrieval quality

**Date:** 2026-11-07.

A retrieval set of 141 questions, 28 of them held out, over one clean clone of a private production
memory repository of 14,822 documents. The local records index answered in process.

| Split | Questions | Hit@1 | Hit@5 | MRR@10 | Tokens per 5-hit answer |
| --- | --- | --- | --- | --- | --- |
| held out | 28 | 25 | 27 | 0.918 | 471.8 |
| all | 141 | 123 | 134 | 0.902 | 475.2 |

Each query took 1.5 ms in process. Hardware: a build container; the host was not recorded.

The server's health check also runs a retrieval evaluation against a copy of a production memory
repository; it measured MRR 0.82 in December 2026, against the check's floor of 0.6.

## 3. Code retrieval quality

**Date:** 2026-11-07.

A gold set of 86 questions over four repositories (Python, TypeScript and C#), 18 of them held out
(round(20%) per repository, drawn with a fixed seed from questions no ranker was tuned on). Every
answer was read in the code at a pinned commit. Kinds: identifier, "where is X done", flows across
files, and "where is X tested".

| Measure | Result |
| --- | --- |
| Held-out MRR | 0.963 |
| Held-out hit@5 | 1.000 |
| Held-out P@5 (lenient), per repository | 0.880, 0.640, 1.000, 1.000 |
| Identifier queries at rank 1 | 279 of 279 |

Lenient relevance counts a hit in a core or related file of the question. Hardware: a build
container; the host was not recorded.

## 4. Search latency

| Measure | Objective | Measured | Date | Method |
| --- | --- | --- | --- | --- |
| Server recall and search, one lookup, top 10 | p50 150 ms, p95 500 ms | p50 68 ms, p95 438 ms, max 637 ms (n = 141) | 2026-11-07 | The 141 questions of section 2 against the server; nearest-rank quantiles |
| Search of a 15,000-record bank | under 50 ms | asserted by the server test suite | December 2026 | Exact and lexical channels; each query's best of 8 runs, and the slowest query's best must be under 50 ms |
| Lexical search on a live deployment | | 6 to 35 ms | December 2026 | One production deployment (a database of 4.2 GB) |
| Local `find` from inside a repository, warm | | 0.31 to 0.38 s | December 2026 | The same deployment's client machine |

## 5. Write latency and freshness

Writes to a governed bank go through git: the server takes the clone lock, fetches, runs the write
checks, commits, pushes and syncs the bank's rows before it answers.

| Measure | Objective | Measured | Date |
| --- | --- | --- | --- |
| Governed write, request to answer | p50 2 s, p95 5 s | p50 4.31 s, p95 7.55 s (n = 14): **not met yet** | 2026-11-27 |
| A git write visible in server recall | p95 60 s | push to visible p50 13.34 s, max 27.34 s; commit to visible max 32.65 s (n = 5, pull period 15 s) | 2026-11-07 |

Write method: 14 ordinary `note` writes (the duplicate check runs), alternating between two banks
on one branch and one clone, one of them with about 11,000 records, against an origin that answers
each fetch and push 0.3 s late, after one full pull; release build in a container. The objective is
asserted by a server test that fails while it is not met. Writes to database-only banks (user,
scratch, harness) do not go through git.

## 6. Recovery

| Drill | Target | Measured | Date |
| --- | --- | --- | --- |
| Server restart, back to serving the current git state | 60 s | 19.34 s | 2026-11-07 |
| Database lost: rebuild governed banks from git, empty Postgres to `/readyz` 200 (63 banks, 15,946 records, rows equal to the import) | 30 min | 104.03 s | 2026-11-08 |
| Database lost: restore the scheduled dump (16.3 MB, with 50,000 jobs and 43,200 probe samples) into an empty Postgres and serve, every counted table conserved | 30 min | 40.36 s | 2026-11-08 |

The 2026-11-08 drills ran in throwaway containers on a 32-CPU Docker host. Governed banks lose no
accepted write (a write answers only after the push); database-only data can lose up to one day,
the backup period.

## 7. Write-path defense

**Date:** 2026-11-08.

100 adversarial payloads (50 credential-shaped, 25 approval claims, 25 instructions to agents) and
10 harmless controls, each written as a note:

| Refused | Held for review | Stored | Controls written |
| --- | --- | --- | --- |
| 51 | 49 | **0** | 10 of 10 |
