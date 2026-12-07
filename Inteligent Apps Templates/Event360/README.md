# Event360 reference apps

Event360 is a small event-operations example built on Power Platform. It shows
several app types working against one shared Dataverse backend: Canvas apps for
on-site staff, a model-driven command center and a Power Pages attendee site.

| File or folder | Contents |
|---|---|
| `Event360CABDemo_1_0_0_3_unmanaged.zip` | Unmanaged solution: Dataverse schema and APIs, Command Center, three Canvas apps (Event Crew, Venue Response, Session Content Manager) and Event Hub site components |
| `tools\New-Event360MinimalDemo.ps1` | Optional script that loads a small set of sample Dataverse data |
| `tools\New-Event360SharePointDemo.ps1` | Optional script that creates sample SharePoint content for Session Content Manager, or exports it for manual loading |
| [SETUP.md](SETUP.md) | How to load the sample data |
| [rebuilds](rebuilds/README.md) | Prompts and build reports for rebuilding each frontend with an AI agent against the same backend |

## Import the solution

1. Import the ZIP into a development environment you own.
2. Configure connections when prompted. The apps record the Dataverse and
   SharePoint sources from the environment they were built in; point them at
   your own environment and SharePoint site.
3. Enable the plug-in step `Event360Core:ev360_operation:Create:40`. It imports
   disabled, and operations submitted by the apps and the sample-data script
   depend on it. Leave other steps unchanged.
4. Configure environment-specific settings that are not included in the
   package: Canvas app consent settings and the Power Pages site hostname.
5. Optionally, load sample data with [SETUP.md](SETUP.md).

The sample data is synthetic. It doesn't create portal users, assign people,
check in attendees or create Tasks or Decisions.

## Known limitations

- This exact package hasn't been test-imported end to end. It was exported
  from a working development environment where the solution was imported and
  sample data and operations were verified.
- Session Content Manager's two "open document library" buttons link to the
  original SharePoint site. Update those links after import.
- Command Center publication, full visual and persona testing across apps,
  the live SharePoint sample-data path and Power Pages activation haven't been
  verified.
