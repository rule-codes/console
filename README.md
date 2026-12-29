# console

Use this package when a command-line program needs to color its output only as far as the terminal allows, or to read key, mouse and paste events from a terminal in raw mode.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/console", branch: "main")`
- `.product(name: "Console", package: "console")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Path` here has the same name as the one of mxcl/path.swift; to use both, write:

`.product(name: "Path", package: "path.swift", moduleAliases: ["Path": "MXPath"])`

Module `Path` here has the same name as the one of mxcl/swift-sh, and no alias is known to build both into one app.

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

Module `XML` here has the same name as the one of apple/swift-mmio, and no alias is known to build both into one app.

## Products

- `Console` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Console

- `Console` (enum)
- `Console.Activity` (struct)
- `Console.Ambiguous` (enum)
- `Console.Capability` (struct)
- `Console.Capability.Color` (enum)
- `Console.Input` (enum)
- `Console.Input.Configuration` (struct)
- `Console.Input.Error` (enum)
- `Console.Output` (enum)
- `Console.Progress` (struct)
- `Console.Question` (struct)
- `Console.Question.Answer` (enum)
- `Console.Question.Error` (enum)
- `Console.Status` (struct)
- `Console.Status.Outcome` (enum)
- `Console.Style` (struct)
