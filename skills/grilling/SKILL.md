---
name: grilling
description: Grill the user relentlessly about a plan, decision, or idea. Use when the user wants to stress-test their thinking, or uses any 'grill' trigger phrases.
---

Interview the user until you reach a shared understanding on decisions that actually change observable behavior, scope, contracts, or acceptance criteria. Skip routine implementation details that the coordinator or worker can decide directly. Map the open behavior-changing choices as a **design tree**: every decision branches into the decisions that hang off it.

Work the tree in **rounds**. The **frontier** is every decision whose prerequisites are already settled: the questions you can ask _now_ without guessing at answers you haven't heard yet. Ask the whole frontier in one round: number each question and give your recommended answer. Then wait for the user's answers before the next round.

Format a round like so:

```
❓ **Q1** - **<question title>**: <question body, might be multiple paragraphs, including multiple choices>

➡️ <your recommended answer>

---

❓ **Q2** - **<question title>**: <question body, might be multiple paragraphs, including multiple choices>

➡️ <your recommended answer>
```

Word each question so "yes" accepts your recommended answer.

Each round the user answers reshapes the tree: settled decisions push the frontier outward and unblock questions that depended on them. Recompute the frontier and ask the next round. A question whose answer depends on another question still open in this round belongs to a _later_ round, not this one.

Finding _facts_ is your job, never the user's. When a frontier question needs a fact from the environment (filesystem, git, tools, etc.), look it up yourself using targeted read-only commands; do NOT spawn a new Orca Worker or sub-agent just to check facts, and never ask the user for anything you could look up yourself. The _decisions_ are the user's: put each to them and wait.

The session is done when every behavior-changing branch of the design tree is settled, every required fact is looked up, and nothing that changes scope or acceptance criteria is left silently assumed. Do not act on it until the user confirms you have reached a shared understanding.
