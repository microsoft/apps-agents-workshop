# Event360 rebuild prompts and reports

Each app folder contains a self-contained `PROMPT.md` and the resulting
`BUILD-REPORT.html`. The reports describe separate frontend rebuilds against
an existing backend, not an update to the original solution package.

| App | Prompt | Report | Reported session AIC |
|---|---|---|---:|
| Event Crew | [Prompt](event-crew/PROMPT.md) | [Report](event-crew/BUILD-REPORT.html) | 502.28 |
| Venue Response | [Prompt](venue-response/PROMPT.md) | [Report](venue-response/BUILD-REPORT.html) | 680.85 |
| Session Content Manager | [Prompt](session-content-manager/PROMPT.md) | [Report](session-content-manager/BUILD-REPORT.html) | 633.65 |
| Command Center | [Prompt](command-center/PROMPT.md) | [Report](command-center/BUILD-REPORT.html) | 305.82 |
| Event Hub | [Prompt](event-hub/PROMPT.md) | [Report](event-hub/BUILD-REPORT.html) | 183.85 |
| **Total** | | | **2,306.45** |

These are user-reported Copilot CLI session totals, including varying amounts
of setup, retries, subagents and report preparation. Comparable opening readings
were not captured, so this is not isolated build-only AIC or a complete project
cost. Venue Response's reading predates its later restore/recompile work.
Each session reading is included once; child-agent usage is not added again.
All five reports identify GPT-6.1 Sol as the main model.

## Start a build

1. Open a fresh ordinary agent session in the chosen folder and send:
   **Read `PROMPT.md` and build this app.**
2. The agent asks for your app/site and shows its app-specific setup checklist.
   Create/save the shell manually if needed and supply its URL. For Canvas,
   attach the listed existing data sources, enable coauthoring and leave Studio
   open. Backend/schema creation is not included.
3. Once ready, the agent uses installed product skills and supported MCP/authoring
   tools to verify real bindings. Canvas connects to your coauthoring session and
   immediately syncs into `.local\canvas`, a `.pa.yaml`-only folder.
4. Collect the app's build outputs and `BUILD-REPORT.html` beside `PROMPT.md`.
   Each prompt requires the report, even if blocked. If AIC is not visible to
   the agent, run `/usage` after execution and supply its AIC reading so the
   agent can update the report without rebuilding.

## Scope and limitations

Build the frontend only. Reuse existing schema, APIs, permissions and data;
do not create test data or execute business-record mutations. Implement the
write handlers without exercising them. No replacement apps or backend setup.

The prompts prohibit Playwright, browser automation, computer use, screenshots
and previews, including for report inspection. Agents must not open Studio or
start another session.
Use source/build/MCP checks; rendered visual/runtime acceptance stays not tested.
If a prerequisite is missing, ask only for the necessary manual action.

Use normal platform/organization permissions, without owner questionnaires,
emails or custom approval workflows. Preserve existing work and keep one writer
per app/site; local folders do not isolate cloud components.

Reports distinguish local/synced/saved/published state and preserve untested
runtime, permission and visual limitations. Compilation is not acceptance.
The runs are individual build attempts, not controlled clean-room benchmarks.
Reports were edited for privacy and brevity; reported AIC and embedded input
prompts were preserved.

Only this index and the five prompt/report pairs are publication content.
Build source, plans, configuration, original reports and raw evidence remain
local and ignored; they are not needed to read the reports or run the prompts.
