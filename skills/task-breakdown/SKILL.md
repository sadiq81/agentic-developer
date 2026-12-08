---
name: task-breakdown
description: Split a piece of work into independent tasks that parallel agents can run without colliding, flagging hotspot files and dependencies. Use when planning.
---

# Task breakdown

1. **Slice vertically.** Each task delivers something testable end to end, not "all the models", then "all the views".
2. **Size:** a task fits in one PR that a reviewer can read in about 15 minutes.
3. **Map files:** list the files each task touches.
4. **Find hotspots:** files touched by more than one task, such as routes (`routes.swift`), app configuration (`configure.swift`, Info.plist, xcconfig), DI registrations (`Container+*.swift`), package manifests and lockfiles, `project.pbxproj`, migration lists and `Localizable.xcstrings`. Give each hotspot one owner, or run those tasks one after another.
5. **Order:** draw the dependencies. Independent tasks run in parallel.

Output:

| Task | Files | Hotspots | Depends on | Parallel? |
| --- | --- | --- | --- | --- |
