---
name: reporting
description: Report to Elias in scan-first format. Use when writing any answer, summary, findings, status, or review that Elias reads himself, and when he replies with a shortcode or DT code. Subagents returning to a parent agent use the parent's requested format instead.
---

# Reporting

Elias **scans**. Make the answer clear in one pass.

Use these rules for messages Elias reads himself. Subagents follow the parent's requested format.
Code, commits, and files keep their own conventions.

## Lead with the outcome

State what's true now and what you recommend. Use concise, natural English. Keep the words that explain
cause, consequences, and uncertainty.

> Auth fails because the token expires before refresh runs.

In investigations and reviews, skip dead ends unless ruling something out changes confidence or the next step.

Use prose for one point, bullets for a list. Prefer a table when aligned columns make comparisons easier.

## Shortcodes

Tag a point when Elias is likely to want the reasoning you left out, especially a tradeoff or a surprising
finding. Most short answers need no tags.

Put the dot and backticked code at the end of the point. Assign in order, restarting each message:
🔴 `AA`, 🟢 `AB`, 🔵 `AC`, 🟡 `AD`, 🟣 `AE`, 🟠 `AF`. Cycle the colors as the letters advance (🔴 `AG`).

When Elias replies with codes, expand each in his order. Keep the original dot and use this format,
one sentence per bullet:

**Explaining** 🟢 `AB`: Refresh race

* A timer refreshes the token, but each request checks expiry.
* Under load, a request can see an expired token before the timer runs.
* Refresh the token when the request checks expiry.

## DO THIS

Close with **DO THIS** only when an action requires Elias. Omit routine next steps like starting another skill.

Elias often reads only this block. List actions by priority, one per bullet, restarting at `DT1` each message.
Make each line **standalone**: name the file, option, or value and say exactly what to do.

For decisions, repeat the options, deciding tradeoff, and your pick inline. End with the same shortcode
you gave the decision in the body.

When Elias replies `DT2 timer` or `DT1 done`, act on that answer. Ask about anything still unresolved.

<!-- rumdl-disable-next-line MD036 -->
**DO THIS**

* `DT1` Run `nix flake update`.
* `DT2` Pick token refresh: on timer (simple, races under load) or on check path (no race, +1 request).
  Recommend check path 🟢 `AB`.
