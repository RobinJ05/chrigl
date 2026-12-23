# Minimal macOS Launcher — Requirements & Feature Specification

> Status: specification only. The app is a stock Xcode scaffold; nothing below is implemented yet.

## 1. Project Overview

Build a small, lightweight, open-source, native macOS launcher focused exclusively on three things:

- Launching applications.
- Performing mathematical calculations.
- Performing time and date calculations.

The application should prioritize simplicity, speed, reliability, privacy and a clean native macOS experience.

It should be a focused alternative to Spotlight, Raycast and Alfred without their unnecessary complexity.

## 2. Core Requirements

### 2.1 Application Launcher

- Search for installed macOS applications.
- Display matching applications as the user types.
- Support fuzzy matching and partial name matching.
- Show application icons and names.
- Launch the selected application by pressing Enter.
- Navigate search results using the arrow keys.
- Support Escape to close the launcher.
- Prioritize frequently or recently launched applications.
- Search locally without relying on external services.

### 2.2 Mathematical Calculator

- Evaluate mathematical expressions directly in the search field.
- Display results instantly while typing.
- Support standard arithmetic:
  - Addition (`+`)
  - Subtraction (`-`)
  - Multiplication (`*`)
  - Division (`/`)
  - Modulo (`%`)
  - Parentheses
  - Decimal numbers
- Support common mathematical functions where practical:
  - Square roots
  - Powers
  - Percentages
  - Basic trigonometry
- Respect mathematical operator precedence.
- Display results clearly.
- Copy the calculated result using a keyboard shortcut.
- Never evaluate arbitrary code or scripts.

Examples:

```
125 * 8      → 1000
150 / 3      → 50
sqrt(144)    → 12
(25 + 75) * 4 → 400
```

### 2.3 Time and Date Calculator

Support natural and structured time calculations.

Required operations:

- Add a duration to a time.
- Subtract a duration from a time.
- Calculate the difference between two times.
- Add or subtract durations.
- Calculate differences between dates.
- Add or subtract days, weeks, months and years.
- Handle time formats such as 12-hour and 24-hour notation.

Examples:

```
14:35 + 2h45m  → 17:20
09:00 - 90m    → 07:30
2h30m + 45m    → 3h15m
09:30 - 17:45  → 8h15m
today + 14 days → calculated date
```

Use the system calendar and locale settings where appropriate.

## 3. User Interface

### General Design

- Minimal floating launcher window.
- Clean, modern, native macOS appearance.
- Follow macOS light and dark mode automatically.
- Small footprint with no unnecessary interface elements.
- Keyboard-first interaction.
- No permanent Dock presence unless explicitly enabled.

### Search Interface

- One unified search/input field.
- Automatically identify whether the input represents:
  - An application search.
  - A mathematical expression.
  - A time/date calculation.
- Display contextual results below the input.
- Keep the interface uncluttered.
- Show the most relevant result first.

### Interaction

- Global keyboard shortcut to open the launcher.
- Enter to execute the selected action.
- Arrow keys to navigate results.
- Escape to dismiss.
- Dedicated shortcut to copy calculation results.

## 4. Technical Requirements

### Technology

- Swift.
- SwiftUI for the interface.
- AppKit for native macOS integration where necessary.
- Native macOS APIs wherever possible.
- No Electron, web technologies or embedded browsers.

### Compatibility

- Target macOS 26 or newer (project deployment target: 26.7.2).
- Support both Apple Silicon and Intel Macs where practical.
- Follow native macOS conventions.

### Performance

- Launch and respond quickly.
- Minimal memory and CPU consumption.
- No unnecessary background processes.
- Avoid expensive indexing or continuous polling.
- Cache application metadata when useful.

## 5. Privacy & Offline Operation

Privacy and local operation are fundamental requirements.

- 100% local processing.
- No network connections.
- No telemetry or analytics.
- No user accounts or authentication.
- No cloud synchronization.
- No external APIs.
- No advertising.
- No collection or transmission of user data.
- No unnecessary permissions.
- No third-party services or dependencies unless absolutely necessary.

Application discovery and calculations must work entirely offline.

## 6. Explicitly Out of Scope

The following features should NOT be implemented:

- AI assistants or AI integrations.
- Plugins or extensions.
- File search.
- Web search.
- Clipboard history.
- Snippet management.
- Window management.
- Automation workflows.
- Shell commands or terminal integration.
- Cloud services.
- Synchronization.
- Team or collaboration features.
- Custom themes or extensive customization.
- Complex settings panels.

Do not introduce features simply because competing launchers offer them.

## 7. Open Source & Maintainability

- Publish the source code under the MIT License.
- Keep the codebase small and modular.
- Prefer native Apple frameworks.
- Minimize third-party dependencies.
- Include clear documentation.
- Provide straightforward build instructions.
- Make the project easy to maintain and extend.

## 8. Definition of Done

The application is considered complete when:

- A global keyboard shortcut opens the launcher.
- Installed applications can be searched and launched.
- Mathematical expressions are evaluated correctly.
- Time and date calculations work correctly.
- All primary interactions are keyboard-accessible.
- The interface feels native to macOS.
- The application operates entirely offline.
- No analytics, telemetry or network dependencies exist.
- The application is lightweight and responsive.

## Guiding Principle

Do less, but do it exceptionally well.

This is not intended to become another general-purpose productivity launcher. It should remain a small, fast, dependable utility for launching applications and performing calculations.
