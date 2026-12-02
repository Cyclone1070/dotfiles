#!/usr/bin/env python3
"""Allow a scheduled root turn to create and finish one goal.

DSH's goal tools intentionally require a direct-human source. Schedules are
user-created, but their messages carry source.kind === "schedule", so the
scheduled maintenance run cannot start the goal it needs for multi-turn work.

This patch keeps the guard for every other producer: only a top-level session
whose current turn contains a schedule message may create a goal. Scheduled
turns can also complete or block that goal so a one-turn failure does not leave
an active goal running. Editing, pausing, resuming, and subagents still require
a direct human.

Run this after updating DSH. It is idempotent.
"""

from pathlib import Path
import os
import subprocess
import sys

GOAL_TOOL = Path(os.environ.get(
    "DSH_TOOL_GOAL",
    "/usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/dsh-tool-goal/lib/index.js",
))
MARKER = "DSH_SCHEDULE_GOAL_AUTHORITY"

source = GOAL_TOOL.read_text()
if MARKER in source:
    print(f"already patched: {GOAL_TOOL}")
    sys.exit(0)

human_block = '''function hasDirectHumanInput(ctx, execution) {
	if (!ctx.agents.roots().includes(execution.agent)) return false;
	return someOpenTurnEvent(execution, (event) => event.type === "user/message" && event.data.source.kind === "user");
}
'''

addition = human_block + '''
/** Whether host-attested scheduled input appears in the current root-agent turn. */
function hasScheduledInput(ctx, execution) {
	if (!ctx.agents.roots().includes(execution.agent)) return false;
	return someOpenTurnEvent(execution, (event) => event.type === "user/message" && event.data.source.kind === "schedule");
}
/**
* DSH_SCHEDULE_GOAL_AUTHORITY: a user-created schedule may create one goal from
* its scheduled root turn. Other non-human producers and subagents stay blocked.
*/
function requireCreateAuthority(ctx, execution) {
	if (hasDirectHumanInput(ctx, execution) || hasScheduledInput(ctx, execution)) return;
	reject("this goal operation requires a direct human turn or a scheduled root turn");
}
'''

if source.count(human_block) != 1:
    raise SystemExit("goal-tool layout changed: hasDirectHumanInput block not unique")
source = source.replace(human_block, addition, 1)

old_create = '''			const execution = goalToolExecution(ctx, exec);
			requireDirectHuman(ctx, execution);
			const goal = ctx.goals.create(execution.agent, {'''
new_create = '''			const execution = goalToolExecution(ctx, exec);
			requireCreateAuthority(ctx, execution);
			const goal = ctx.goals.create(execution.agent, {'''
if source.count(old_create) != 1:
    raise SystemExit("goal-tool layout changed: create_goal authority call not unique")
source = source.replace(old_create, new_create, 1)

old_completion = '''function completionAuthority(ctx, execution) {
	if (hasDirectHumanInput(ctx, execution)) return { kind: "direct-human" };'''
new_completion = '''function completionAuthority(ctx, execution) {
	if (hasDirectHumanInput(ctx, execution)) return { kind: "direct-human" };
	if (hasScheduledInput(ctx, execution)) return { kind: "scheduled" };'''
if source.count(old_completion) != 1:
    raise SystemExit("goal-tool layout changed: completionAuthority block not unique")
source = source.replace(old_completion, new_completion, 1)

GOAL_TOOL.write_text(source)
subprocess.run(["node", "--check", str(GOAL_TOOL)], check=True)
print(f"patched: {GOAL_TOOL}")
