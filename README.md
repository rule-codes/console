# console

Use this package when a command-line program needs to color its output only as far as the terminal allows, to ask its user questions, to show progress, or to read key, mouse and paste events from a terminal in raw mode.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/console", branch: "main")`
- `.product(name: "Console", package: "console")`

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
